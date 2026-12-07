//! A minimal, tmux-shaped zellij status bar.
//!
//! Renders a single line with:
//!   [ leader ][ session ][ 1 · nvim ][ 2 · fish ]............[ /path/to/cwd ]
//!
//! - The leader pill only appears while the leader (`tmux`) mode is active.
//! - Tabs show their number and the program in their pane, renumbered from the
//!   tab's position, so moving a tab renumbers it.
//! - Unfocused tabs have no background; the focused tab is accent-on-bgSubtle.
//! - The focused pane's working directory is read through the plugin API, so it
//!   updates live and tracks pane focus (unlike shelling out from a command
//!   widget).
//!
//! Colours are passed in from the Nix module via plugin config so the bar
//! follows `config.theme.colours`.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use zellij_plugins::{background, display_width, style, Palette, RESET};
use zellij_tile::graphemes;
use zellij_tile::prelude::*;

const MAX_PATH: usize = 35;

// Seconds between program re-reads. A shell retitles the pane before it execs
// the command, so the first answer can be a wrapper script's interpreter; the
// poll settles that without waiting for another pane event.
const PROGRAM_POLL_SECONDS: f64 = 1.0;

/// A tab's two names: the `display` name carried by the latest `TabUpdate`,
/// and the `stored` (user-set) name from `get_tab_info`. Caching the display
/// name lets `refresh_tab_names` skip the blocking host call when nothing has
/// changed.
#[derive(Clone)]
struct TabName {
    display: String,
    stored: String,
}

/// The program a tab shows: the pane it was read from and that pane's title at
/// the time. Both are part of the event payload, so comparing them against the
/// cache avoids the blocking `get_pane_running_command` host call.
#[derive(Clone, PartialEq)]
struct TabProgram {
    pane: PaneId,
    title: String,
    program: String,
}

#[derive(Default)]
struct State {
    mode: InputMode,
    session_name: Option<String>,
    tabs: Vec<TabInfo>,
    // Per-tab names keyed by stable tab id: the display name from `TabUpdate`
    // and the stored name from `get_tab_info`. See `TabName` / `refresh_tab_names`.
    tab_names: BTreeMap<usize, TabName>,
    // Per-tab program labels keyed by tab id. See `TabProgram` /
    // `refresh_tab_programs`.
    tab_programs: BTreeMap<usize, TabProgram>,
    // Live pane manifest, used to find an existing yazi pane to focus.
    pane_manifest: PaneManifest,
    // Display form of the last known *terminal* cwd (see `refresh_cwd`).
    cwd: Option<String>,
    // Raw form of the same path, handed to keybind actions (new tab / yazi).
    cwd_path: Option<PathBuf>,
    home: Option<PathBuf>,
    config: BTreeMap<String, String>,
    palette: Palette,
    zellij_bin: String,
    yazi_bin: String,
    // This bar instance's own plugin id, used to tell which tab it lives in.
    plugin_id: u32,
    // Host APIs (get_focused_pane_info/get_pane_cwd) need the
    // ReadApplicationState permission; calling them before zellij has
    // registered it panics, so wait for the result.
    permitted: bool,
}

register_plugin!(State);

impl ZellijPlugin for State {
    fn load(&mut self, configuration: BTreeMap<String, String>) {
        self.zellij_bin = configuration
            .get("zellij_bin")
            .cloned()
            .unwrap_or_else(|| "zellij".to_owned());
        self.yazi_bin = configuration
            .get("yazi_bin")
            .cloned()
            .unwrap_or_else(|| "yazi".to_owned());
        self.home = configuration
            .get("home")
            .map(PathBuf::from)
            .or_else(|| std::env::var("HOME").ok().map(PathBuf::from));
        self.config = configuration;
        self.palette = Palette::from_configuration(&self.config);
        self.plugin_id = get_plugin_ids().plugin_id;
        // RunCommands lets the bar answer keybind `MessagePlugin` actions by
        // running `zellij action ...` (new tab with cwd / yazi popup toggle).
        request_permission(&[
            PermissionType::ReadApplicationState,
            PermissionType::RunCommands,
        ]);
        subscribe(&[
            EventType::ModeUpdate,
            EventType::TabUpdate,
            EventType::PaneUpdate,
            EventType::CwdChanged,
            EventType::Timer,
            EventType::PermissionRequestResult,
        ]);
        set_timeout(PROGRAM_POLL_SECONDS);
    }

    fn update(&mut self, event: Event) -> bool {
        match event {
            Event::PermissionRequestResult(PermissionStatus::Granted) => {
                self.permitted = true;
                // Only now can the pane become non-selectable: while the
                // permission prompt is up it must remain focusable.
                set_selectable(false);
                self.refresh_tab_names();
                self.refresh_tab_programs(false);
                self.refresh_cwd()
            },
            Event::PermissionRequestResult(PermissionStatus::Denied) => {
                set_selectable(false);
                false
            },
            Event::ModeUpdate(mode_info) => {
                self.mode = mode_info.mode;
                self.session_name = mode_info.session_name;
                true
            },
            Event::TabUpdate(tabs) => {
                self.tabs = tabs;
                self.refresh_tab_names();
                self.refresh_tab_programs(false);
                true
            },
            Event::PaneUpdate(pane_manifest) => {
                self.pane_manifest = pane_manifest;
                if self.permitted {
                    // Both run every time: the bar re-renders when either the
                    // labels or the cwd changed.
                    let labels_changed = self.refresh_tab_programs(false);
                    let cwd_changed = self.refresh_cwd();
                    labels_changed || cwd_changed
                } else {
                    false
                }
            },
            Event::Timer(_) => {
                let labels_changed = self.refresh_tab_programs(true);
                set_timeout(PROGRAM_POLL_SECONDS);
                labels_changed
            },
            // Focus changes show up as pane updates; cwd changes arrive directly.
            Event::CwdChanged(..) => {
                if self.permitted {
                    self.refresh_cwd()
                } else {
                    false
                }
            },
            _ => false,
        }
    }

    /// Keybind `MessagePlugin "zjbar" { name "..."; payload "..."; }` actions
    /// and `zellij action pipe` messages arrive here.
    ///
    /// A pipe fans out to every bar instance (one per tab); `in_focused_tab`
    /// keeps that to the bar in the focused tab, so one keypress opens/moves
    /// exactly one thing. The `None` end-of-pipe marker that
    /// `zellij action pipe` appends after the real payload is ignored.
    fn pipe(&mut self, pipe_message: PipeMessage) -> bool {
        let Some(payload) = pipe_message.payload.as_deref() else {
            return false;
        };
        if self.permitted && self.in_focused_tab() {
            match pipe_message.name.as_str() {
                "new-tab" => self.open_new_tab(Some(payload).filter(|name| !name.is_empty())),
                "toggle-yazi" => self.toggle_yazi(),
                _ => {},
            }
        }
        false
    }

    fn render(&mut self, _rows: usize, cols: usize) {
        let bg = self.palette.bg;
        let fg_mid = self.palette.fg_mid;
        let accent = self.palette.accent;
        let bg_subtle = self.palette.bg_subtle;
        let yellow = self.palette.yellow;
        let teal = self.palette.teal;

        // The cwd is right-aligned. Compute it first so the left side can be
        // truncated to fit instead of pushing it off the (single-row) bar.
        let mut right = String::new();
        let mut right_w = 0usize;
        if let Some(cwd) = &self.cwd {
            let label = format!(" {cwd} ");
            let width = display_width(&label);
            // Drop the cwd entirely rather than overflow a very narrow bar.
            if width < cols {
                right = style(&label, teal, bg, true);
                right_w = width;
            }
        }
        let budget = cols.saturating_sub(right_w);

        // Build the left side as (rendered, width) segments, then keep as many
        // as fit in the budget. Trailing tabs are dropped (with an ellipsis)
        // when the bar is too narrow for everything.
        let mut segments: Vec<(String, usize)> = Vec::new();
        if self.mode == InputMode::Tmux {
            let label = " leader ";
            segments.push((style(label, bg, yellow, true), display_width(label)));
        }
        if let Some(session) = &self.session_name {
            let label = format!(" {} ", session.to_lowercase());
            segments.push((style(&label, bg, accent, true), display_width(&label)));
        }
        for tab in &self.tabs {
            let index = tab.position + 1;
            let name = self.tab_label(tab);
            // The focused tab gets extra left/right margin around its number.
            let (label, fg, tab_bg, bold) = if tab.active {
                (format!("  {index}{name}  "), accent, bg_subtle, true)
            } else {
                (format!(" {index}{name} "), fg_mid, bg, false)
            };
            let width = display_width(&label);
            segments.push((style(&label, fg, tab_bg, bold), width));
        }

        // A neutral gap between elements so coloured pills don't touch.
        let gap = style(" ", bg, bg, false);
        let mut left = String::new();
        let mut left_w = 0usize;
        let mut truncated = false;
        for (index, (text, width)) in segments.iter().enumerate() {
            let separator = if index > 0 { 1 } else { 0 };
            if left_w + separator + width > budget {
                truncated = true;
                break;
            }
            if index > 0 {
                left.push_str(&gap);
                left_w += 1;
            }
            left.push_str(text);
            left_w += width;
        }
        if truncated && left_w + 1 <= budget {
            left.push_str(&style("…", fg_mid, bg, false));
            left_w += 1;
        }

        let pad = cols.saturating_sub(left_w + right_w);
        let mut out = String::new();
        out.push_str(RESET);
        out.push_str(&background(bg));
        out.push_str(&left);
        if pad > 0 {
            // Re-assert the bar background: the padding must not inherit the
            // last segment's colours (e.g. a focused rightmost tab).
            out.push_str(&background(bg));
            out.push_str(&" ".repeat(pad));
        }
        out.push_str(&right);
        // Clear the remainder of the row with the bar background, then reset.
        out.push_str(&format!("{}\x1b[0K\x1b[0m", background(bg)));
        print!("{out}");
    }
}

impl State {
    /// Cache the stored (user-set) tab names, which the `TabUpdate` event does
    /// not reliably carry (it sends the pane title instead once frames render
    /// titles). `get_tab_info` is a blocking host round-trip, so only make it
    /// when a tab's display name changed since the last fetch; a steady-state
    /// update then performs no host calls at all.
    fn refresh_tab_names(&mut self) {
        if !self.permitted {
            return;
        }
        let mut names = BTreeMap::new();
        for tab in &self.tabs {
            if let Some(cached) = self.tab_names.get(&tab.tab_id) {
                if cached.display == tab.name {
                    names.insert(tab.tab_id, cached.clone());
                    continue;
                }
            }
            if let Some(info) = get_tab_info(tab.tab_id) {
                names.insert(
                    tab.tab_id,
                    TabName {
                        display: tab.name.clone(),
                        stored: info.name,
                    },
                );
            }
        }
        self.tab_names = names;
    }

    /// Cache the program each tab is showing. The foreground command is only
    /// available through a blocking host call, so a normal pass re-asks for a
    /// tab only when its pane or that pane's title changed. A forced pass (the
    /// timer) re-asks for every tab: shells retitle the pane before they exec a
    /// command, so the answer at that instant can be the wrapper script's
    /// interpreter rather than the command. Returns whether any label changed,
    /// so the caller can re-render.
    fn refresh_tab_programs(&mut self, force: bool) -> bool {
        if !self.permitted {
            return false;
        }
        let mut programs = BTreeMap::new();
        for tab in &self.tabs {
            let Some(pane) = self.label_pane(tab.position) else {
                continue;
            };
            let id = pane_id(pane);
            if !force {
                if let Some(cached) = self.tab_programs.get(&tab.tab_id) {
                    if cached.pane == id && cached.title == pane.title {
                        programs.insert(tab.tab_id, cached.clone());
                        continue;
                    }
                }
            }
            programs.insert(
                tab.tab_id,
                TabProgram {
                    pane: id,
                    title: pane.title.clone(),
                    program: program_name(id),
                },
            );
        }
        let changed = programs != self.tab_programs;
        self.tab_programs = programs;
        changed
    }

    /// The pane whose program names a tab: its focused tiled pane, else the
    /// first tiled terminal pane, so plugin bars and floating popups do not
    /// take over the label.
    fn label_pane(&self, position: usize) -> Option<&PaneInfo> {
        let panes = self.pane_manifest.panes.get(&position)?;
        panes
            .iter()
            .find(|pane| !pane.is_plugin && !pane.is_floating && pane.is_focused)
            .or_else(|| {
                panes
                    .iter()
                    .find(|pane| !pane.is_plugin && !pane.is_floating)
            })
            .or_else(|| panes.iter().find(|pane| !pane.is_plugin))
    }

    /// The text after a tab's number: a user-set tab name, else the program in
    /// the tab's pane, else nothing. The stored name wins because renaming a tab
    /// is an explicit statement about what belongs in it.
    fn tab_label(&self, tab: &TabInfo) -> String {
        let stored = self
            .tab_names
            .get(&tab.tab_id)
            .map(|name| name.stored.as_str())
            .unwrap_or("");
        let name = if stored.is_empty() || is_default_tab_name(stored) {
            self.tab_programs
                .get(&tab.tab_id)
                .map(|tab_program| tab_program.program.as_str())
                .unwrap_or("")
        } else {
            stored
        };
        if name.is_empty() {
            String::new()
        } else {
            format!(" · {}", name.to_lowercase())
        }
    }

    /// Re-read the focused pane's cwd. Returns whether it changed (so zellij
    /// knows to re-render).
    fn refresh_cwd(&mut self) -> bool {
        if !self.permitted {
            return false;
        }

        // Only terminal panes report a cwd. When a plugin (eg. the command
        // palette) takes focus there is nothing to read; keep the last known
        // terminal cwd so the bar and the keybind actions still have a target.
        let Some(path) = get_focused_pane_info()
            .ok()
            .and_then(|(_tab, pane_id)| get_pane_cwd(pane_id).ok())
        else {
            return false;
        };

        let display = display_path(&path, self.home.as_deref());
        if self.cwd.as_deref() == Some(display.as_str())
            && self.cwd_path.as_deref() == Some(path.as_path())
        {
            return false;
        }
        self.cwd = Some(display);
        self.cwd_path = Some(path);
        true
    }

    /// Open a new tab, carrying over the focused pane's working directory.
    fn open_new_tab(&self, name: Option<&str>) {
        let cwd = self
            .cwd_path
            .as_ref()
            .map(|path| path.display().to_string());
        let mut argv = self.zellij_argv();
        argv.push("action".to_owned());
        argv.push("new-tab".to_owned());
        if let Some(name) = name.filter(|name| !name.is_empty()) {
            argv.push("--name".to_owned());
            argv.push(name.to_owned());
        }
        if let Some(cwd) = cwd {
            argv.push("--cwd".to_owned());
            argv.push(cwd);
        }
        self.run_zellij(&argv);
    }

    /// Focus (or open) a floating yazi popup, closing it when it already has
    /// focus. Mirrors the tmux `leader e` popup toggle.
    fn toggle_yazi(&self) {
        if let Ok((_tab, pane_id)) = get_focused_pane_info() {
            if is_yazi(pane_id) && pane_is_floating(pane_id) {
                let target = pane_ref(pane_id);
                self.run_action(&["close-pane", "--pane-id", target.as_str()]);
                return;
            }
        }
        if let Some(pane_id) = self.find_yazi_pane() {
            let target = pane_ref(pane_id);
            self.run_action(&["focus-pane-id", target.as_str()]);
            return;
        }

        let cwd = self
            .cwd_path
            .as_ref()
            .map(|path| path.display().to_string());
        let coord = |key: &str, default: &str| {
            self.config
                .get(key)
                .cloned()
                .unwrap_or_else(|| default.to_owned())
        };
        let x = coord("yazi_x", "7%");
        let y = coord("yazi_y", "7%");
        let width = coord("yazi_width", "86%");
        let height = coord("yazi_height", "86%");
        let mut argv = self.zellij_argv();
        argv.extend(
            ["action", "new-pane", "--floating", "--close-on-exit", "--x"]
                .iter()
                .map(|arg| (*arg).to_owned()),
        );
        argv.push(x);
        argv.push("--y".to_owned());
        argv.push(y);
        argv.push("--width".to_owned());
        argv.push(width);
        argv.push("--height".to_owned());
        argv.push(height);
        if let Some(cwd) = cwd {
            argv.push("--cwd".to_owned());
            argv.push(cwd);
        }
        argv.push("--".to_owned());
        argv.push(self.yazi_bin.clone());
        self.run_zellij(&argv);
    }

    /// The start of a `zellij` invocation for this session. The CLI cannot tell
    /// which session a plugin belongs to, so without `--session` it fails once
    /// two sessions are running.
    fn zellij_argv(&self) -> Vec<String> {
        let mut argv = vec![self.zellij_bin.clone()];
        if let Some(session) = &self.session_name {
            argv.push("--session".to_owned());
            argv.push(session.clone());
        }
        argv
    }

    fn run_zellij(&self, argv: &[String]) {
        let argv: Vec<&str> = argv.iter().map(String::as_str).collect();
        run_command(&argv, BTreeMap::new());
    }

    /// Run a `zellij action ...` command with the bar as the caller.
    fn run_action(&self, args: &[&str]) {
        let mut argv = self.zellij_argv();
        argv.push("action".to_owned());
        argv.extend(args.iter().map(|arg| (*arg).to_owned()));
        self.run_zellij(&argv);
    }

    /// Whether this bar instance lives in the currently focused tab. A pipe to
    /// the `zjbar` alias reaches every tab's bar, so this gate keeps exactly
    /// one instance acting on a control message.
    fn in_focused_tab(&self) -> bool {
        matches!(
            (
                self.position_of(PaneId::Plugin(self.plugin_id)),
                self.focused_tab_position()
            ),
            (Some(own), Some(focused)) if own == focused
        )
    }

    /// Tab position that holds the focused pane. The manifest is keyed by tab
    /// position, while `get_focused_pane_info` returns IDs, so match by pane.
    fn focused_tab_position(&self) -> Option<usize> {
        let (_tab, focused) = get_focused_pane_info().ok()?;
        self.position_of(focused)
    }

    fn position_of(&self, target: PaneId) -> Option<usize> {
        self.pane_manifest
            .panes
            .iter()
            .find(|(_, panes)| panes.iter().any(|pane| pane_id(pane) == target))
            .map(|(position, _)| *position)
    }

    /// Floating pane running yazi in the focused tab, if any. Looking only at
    /// this tab keeps the popup local instead of jumping to another tab's yazi.
    fn find_yazi_pane(&self) -> Option<PaneId> {
        let panes = self
            .pane_manifest
            .panes
            .get(&self.focused_tab_position()?)?;
        panes.iter().find_map(|pane| {
            if pane.is_plugin || !pane.is_floating {
                return None;
            }
            let pane_id = PaneId::Terminal(pane.id);
            is_yazi(pane_id).then_some(pane_id)
        })
    }
}

/// zellij's auto-generated tab names look like `Tab #3`.
fn is_default_tab_name(name: &str) -> bool {
    name.strip_prefix("Tab #")
        .is_some_and(|rest| !rest.is_empty() && rest.chars().all(|c| c.is_ascii_digit()))
}

/// The `terminal_<id>` / `plugin_<id>` string Zellij's CLI expects.
fn pane_ref(pane_id: PaneId) -> String {
    match pane_id {
        PaneId::Terminal(id) => format!("terminal_{id}"),
        PaneId::Plugin(id) => format!("plugin_{id}"),
    }
}

fn pane_id(pane: &PaneInfo) -> PaneId {
    if pane.is_plugin {
        PaneId::Plugin(pane.id)
    } else {
        PaneId::Terminal(pane.id)
    }
}

/// Basename of the command a pane is running, as zellij reports its argv.
fn program_name(pane_id: PaneId) -> String {
    get_pane_running_command(pane_id)
        .ok()
        .and_then(|argv| argv.into_iter().next())
        .and_then(|command| {
            Path::new(&command)
                .file_name()
                .map(|name| name.to_string_lossy().into_owned())
        })
        .unwrap_or_default()
}

/// Whether the pane's foreground process is yazi.
fn is_yazi(pane_id: PaneId) -> bool {
    program_name(pane_id) == "yazi"
}

/// Whether the pane is currently floating (tiled panes should never be
/// mistaken for the yazi popup).
fn pane_is_floating(pane_id: PaneId) -> bool {
    get_pane_info(pane_id)
        .map(|info| info.is_floating)
        .unwrap_or(false)
}

/// Show `~` for the home directory and keep the tail of long paths, matching
/// the tmux status bar's formatter.
fn display_path(path: &Path, home: Option<&Path>) -> String {
    let display = match home.and_then(|h| path.strip_prefix(h).ok()) {
        Some(rel) => {
            let rel_str = rel.display().to_string();
            if rel_str.is_empty() {
                "~".to_string()
            } else {
                format!("~/{rel_str}")
            }
        },
        None => path.display().to_string(),
    };

    graphemes::truncate_start(&display, MAX_PATH, "...").into_owned()
}
