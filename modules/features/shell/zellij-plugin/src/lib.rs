//! Helpers shared by the two plugins.
//!
//! zjbar and zjcmd are separate wasm modules, so this library is compiled into
//! each. It holds the parts both need: palette lookup, ANSI styling and
//! grapheme-aware fitting.

use std::collections::BTreeMap;
use zellij_tile::graphemes;

pub type Rgb = (u8, u8, u8);

pub const RESET: &str = "\u{1b}[0m";

/// The colours the Nix module passes in, with visible fallbacks for the case
/// where a plugin is started without its configuration.
#[derive(Default)]
pub struct Palette {
    pub bg: Rgb,
    pub bg_subtle: Rgb,
    pub fg_mid: Rgb,
    pub accent: Rgb,
    pub yellow: Rgb,
    pub teal: Rgb,
}

impl Palette {
    pub fn from_configuration(configuration: &BTreeMap<String, String>) -> Self {
        let colour = |key: &str, fallback: Rgb| {
            configuration
                .get(key)
                .and_then(|value| parse_hex(value))
                .unwrap_or(fallback)
        };
        Palette {
            bg: colour("bg", (0, 0, 0)),
            bg_subtle: colour("bg_subtle", (40, 40, 40)),
            fg_mid: colour("fg_mid", (128, 128, 128)),
            accent: colour("accent", (255, 255, 255)),
            yellow: colour("yellow", (255, 255, 255)),
            teal: colour("teal", (255, 255, 255)),
        }
    }
}

/// Parse `#rrggbb` or `rrggbb` from the plugin configuration.
pub fn parse_hex(value: &str) -> Option<Rgb> {
    let value = value.trim().trim_start_matches('#');
    let bytes = value.as_bytes();
    // Require exactly 6 ASCII hex digits so the byte slicing below cannot hit a
    // UTF-8 boundary, and so odd input is rejected up front.
    if bytes.len() != 6 || !bytes.iter().all(u8::is_ascii_hexdigit) {
        return None;
    }
    Some((
        u8::from_str_radix(&value[0..2], 16).ok()?,
        u8::from_str_radix(&value[2..4], 16).ok()?,
        u8::from_str_radix(&value[4..6], 16).ok()?,
    ))
}

/// One styled run. Every run resets attributes first and then sets both fg and
/// bg, so neither colours nor bold can bleed into the next run (and
/// `bold: false` really does mean regular weight).
pub fn style(text: &str, fg: Rgb, bg: Rgb, bold: bool) -> String {
    let bold = if bold { "\u{1b}[1m" } else { "" };
    let (r, g, b) = fg;
    format!(
        "{RESET}{bold}\u{1b}[38;2;{r};{g};{b}m{}{text}",
        background(bg)
    )
}

pub fn background((r, g, b): Rgb) -> String {
    format!("\u{1b}[48;2;{r};{g};{b}m")
}

/// A full-width row filled with `bg`. Zellij draws the pane frame, so each row
/// spans the whole width and carries its own background.
pub fn row(text: &str, cols: usize, fg: Rgb, bg: Rgb, bold: bool) -> String {
    style(&pad_to(text, cols), fg, bg, bold)
}

/// A row with a block caret (an inverse-video space) at the end. Zellij draws
/// no terminal cursor for plugin panes, so the caret is rendered as text.
pub fn input_row(text: &str, cols: usize, fg: Rgb, bg: Rgb, bold: bool) -> String {
    let text = truncate(text, cols.saturating_sub(1));
    let pad = cols.saturating_sub(graphemes::display_width(text) + 1);
    format!(
        "{}{} \u{1b}[27m{}",
        style(text, fg, bg, bold),
        "\u{1b}[7m",
        " ".repeat(pad)
    )
}

pub fn display_width(text: &str) -> usize {
    graphemes::display_width(text)
}

/// Cut to at most `cols` columns without splitting a grapheme.
pub fn truncate(text: &str, cols: usize) -> &str {
    graphemes::prefix_within(text, cols).0
}

pub fn pad_to(text: &str, cols: usize) -> String {
    let text = truncate(text, cols);
    let width = display_width(text);
    format!("{text}{}", " ".repeat(cols.saturating_sub(width)))
}

/// Case-insensitive subsequence match. Higher scores are better; consecutive
/// matches and matches near the start score higher.
pub fn fuzzy_score(needle: &str, haystack: &str) -> Option<i32> {
    let needle: Vec<char> = needle
        .to_lowercase()
        .chars()
        .filter(|character| !character.is_whitespace())
        .collect();
    if needle.is_empty() {
        return Some(0);
    }
    let haystack: Vec<char> = haystack.to_lowercase().chars().collect();
    let mut score = 0i32;
    let mut needle_index = 0usize;
    let mut previous_match: Option<usize> = None;
    for (index, character) in haystack.iter().enumerate() {
        if needle_index < needle.len() && *character == needle[needle_index] {
            score += 1;
            if previous_match == Some(index.wrapping_sub(1)) {
                score += 5;
            }
            if index == 0 {
                score += 3;
            }
            previous_match = Some(index);
            needle_index += 1;
        }
    }
    (needle_index == needle.len()).then_some(score)
}
