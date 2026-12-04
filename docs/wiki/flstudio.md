# FL Studio on Wine

This guide covers running FL Studio on NixOS through the `flstudio` wrapper: how the Wine prefix is built, how to install the DAW from an Image-Line account, how audio and MIDI reach PipeWire, and what to check when something is silent.

Image-Line ships FL Studio for Windows and macOS only. There is no Linux build, so it runs under Wine, with **WineASIO** as the ASIO driver so the audio lands in PipeWire's JACK server instead of Wine's ALSA shim.

---

## The wrapper

The module at [`modules/features/apps/flstudio.nix`](../../modules/features/apps/flstudio.nix) is enabled per host with `features.flstudio.enable = true`. It installs one command:

| Command | What it does |
| :--- | :--- |
| `flstudio` | Launch the installed `FL64.exe`. Creates the prefix first if it is missing. |
| `flstudio setup` | Create the prefix, install the winetricks verbs, register WineASIO. |
| `flstudio install <file.exe>` | Run a Windows installer in the prefix. Used for FL Studio itself and for Windows plugins. |
| `flstudio settings` | Open the WineASIO panel, where the buffer size lives. |
| `flstudio winetricks <args...>` | Run `winetricks` against the same prefix. |
| `flstudio winecfg` | Open the prefix in `winecfg`. |

Every command sets the same environment, so the prefix, the WineASIO DLL path and the JACK client library are always consistent. Wrapping the raw `wine` binary by hand skips those variables and the ASIO driver will not register.

---

## What the module builds

| Piece | Value | Why |
| :--- | :--- | :--- |
| Wine | `wineWow64Packages.staging` | 32/64 multiarch build; `winetricks` verbs and 32-bit plugin installers still need the 32-bit side |
| Prefix | `${XDG_DATA_HOME:-~/.local/share}/flstudio/prefix` | User data, never in the Nix store |
| WineASIO | `pkgs.wineasio` 1.3.0 | ASIO driver that speaks JACK to PipeWire |
| PipeWire period | `default.clock.quantum = 256` | The stock 1024 is 21 ms per block |
| WineASIO buffer | 256 samples, seeded once | Matches the graph period |

Nothing about FL Studio itself is built by Nix. The store holds the wrapper and the Wine build; the DAW, its settings and your projects live in the prefix under your home directory.

### Why the wrapper carries `WINEDLLPATH`

Wine strips the `64` from a `system32` DLL name when it looks for the unix half, so a `wineasio64.dll` in the prefix is resolved as `wineasio.dll`. The nixpkgs package ships `wineasio64.dll` and `wineasio64.dll.so`, so the module builds a second tree with both names and points `WINEDLLPATH` at it. Removing that variable breaks ASIO registration.

`wineasio64.dll.so` links `libjack.so.0`, and the nixpkgs build does not record one. The wrapper puts `pkgs.pipewire.jack/lib` on `LD_LIBRARY_PATH` for that reason.

---

## Installing FL Studio

The installer is the one thing Nix cannot fetch: it sits behind your Image-Line account.

### 1. Download the Windows installer

Sign in at [image-line.com](https://www.image-line.com), open your account's downloads page and take the **Windows** installer. It is a single `.exe` named roughly `flstudio_win64_<version>.exe`. Keep it in `~/Downloads`; you will want it again for the next release.

### 2. Run it through the wrapper

```bash
flstudio install ~/Downloads/flstudio_win64_24.1.2.exe
```

The first run also builds the prefix: `wineboot` creates it, then `winetricks -q corefonts gdiplus vcrun2019` downloads fonts and the Visual C++ runtime. Both steps need network access. Expect a couple of minutes and a few hundred megabytes.

### 3. Follow the installer

Leave the paths and components at their defaults. The installer asks for your Image-Line account, which is what unlocks the licence. The result is `C:\Program Files\Image-Line\FL Studio <version>\FL64.exe` inside the prefix, which is where the wrapper looks.

### 4. Sign in inside FL Studio

```bash
flstudio
```

If the installer did not register the account, FL Studio starts in demo mode. Use the sign-in option in the help or account menu with the same credentials. The licence is then stored in the prefix, so later launches do not ask again.

### 5. Confirm the audio device

Press `F10`, open the **Audio** tab and pick **WineASIO** as the device. FL should report 256 samples and a 48 kHz sample rate. If WineASIO is missing from the list, run `flstudio setup` and look for `Successfully registered DLL` in the output.

---

## Audio path

FL Studio hands its output to WineASIO, WineASIO opens a JACK client, and PipeWire's JACK server schedules it. The AutoEq sink in front of your DAC still applies.

| Setting | Where | Value |
| :--- | :--- | :--- |
| Device | FL Studio, `F10` then Audio | `WineASIO` |
| Buffer | `flstudio settings` | 256, raise to 512 or 1024 on crackle |
| Periods | `flstudio settings` | 2 (WineASIO default) |
| Graph period | `99-flstudio` PipeWire fragment | 256 |

The buffer in `flstudio settings` is written to `HKCU\Software\Wine\WineASIO` and is only read when the driver opens. Close FL before changing it.

The 256 quantum costs one wakeup every 5.3 ms for every audio client, not just FL. That is the trade for playing into it without a delay you can hear. Check what the graph is actually running with:

```bash
pw-top
```

The `QUANT` column should read 256 next to FL's node. If it shows 1024, another client is holding the graph at a larger period.

While tracking, turn the equaliser off to keep the graph short: run `pipewire-eq off` before you start and `pipewire-eq on` when you are done.

See the [Media & Audio Stack Guide](media-audio.md) for what the AutoEq sinks do.

---

## MIDI

Wine talks to the kernel's ALSA sequencer, which already lists class-compliant USB MIDI devices. Plug the keyboard in before starting FL, then press `F10`, open the **MIDI** tab and enable the input port. Pick a controller type if you have a script for it, otherwise a generic controller works.

Devices that need a Windows-only editor application for configuration still work as controllers once configured elsewhere, but their vendor software will not. Bluetooth MIDI is not part of this path; connect by USB.

---

## Plugins and samples

Plugins are Windows binaries and must live inside the prefix. Run any plugin installer the same way as FL Studio:

```bash
flstudio install ~/Downloads/SomePlugin_Setup.exe
```

Then open FL's plugin manager (`Options` then `Manage plugins`) and scan. The paths FL checks by default are inside the prefix:

| Kind | Path in the prefix |
| :--- | :--- |
| VST3 | `drive_c/Program Files/Common Files/VST3` |
| VST2 | `drive_c/Program Files/VstPlugins` |

Native Linux plugins cannot be loaded by FL under Wine. Yabridge solves the opposite problem, running Windows plugins inside a native Linux host, so it is not used here.

Sample packs are large, and the prefix lives on the root filesystem. Put the library on the data volume and map it in:

```bash
mkdir -p /data/Media/Samples
ln -s /data/Media/Samples ~/.local/share/flstudio/prefix/drive_c/Samples
```

Then add `C:\Samples` under `Options`, `File settings`, `Browser extra search folders`. Wine follows the symlink, and the samples stay out of the root filesystem.

---

## Projects and backups

FL Studio saves to `C:\users\<name>\Documents\Image-Line\FL Studio\Projects`, which resolves to `~/.local/share/flstudio/prefix/drive_c/users/<name>/Documents/Image-Line/`. Point it at the data volume if the projects grow, using the same symlink trick as the samples, or save through the `Z:` drive that already maps to `/`.

Everything to keep is in one directory:

```bash
cp -a ~/.local/share/flstudio ~/Backups/
```

That is the prefix, the licence, the plugin installations and your project settings. Rebuilding NixOS does not touch any of it.

---

## Updating

For a new FL Studio release, download the installer again and run `flstudio install` on it. It overwrites the program files in the prefix and keeps your settings and plugins.

A Wine upgrade arrives with the next `nixos-rebuild`. The first launch afterwards upgrades the prefix to the new Wine version, which takes a moment and is not reversible, so keep the backup above if a Wine change ever breaks FL.

---

## Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| `flstudio: no FL Studio install found` | Installer not run, or installed elsewhere | Run `flstudio install <file.exe>`, or use the default install path |
| No audio, device list has no WineASIO | ASIO registration missing | `flstudio setup`, then look for `Successfully registered DLL` |
| Audio plays but crackles or drops | Buffer too small for the graph | Raise the buffer to 512 in `flstudio settings`, close and reopen FL |
| Latency higher than the buffer suggests | Another client pinned the graph at 1024 | Check `QUANT` in `pw-top` and close the offending client |
| `pw-top` shows no FL node | WineASIO failed to open the JACK client | Run `WINEDEBUG=fixme+all flstudio` from a terminal and read the output |
| Text renders as boxes | `corefonts` verb missing | `flstudio winetricks corefonts` |
| Playlist flickers on the NVIDIA host | FL's hardware rendering through XWayland | Turn off FL's GPU rendering in its settings |
| Dragging a file from the host file manager does nothing | XWayland to Wine drag and drop is one way | Copy the file into the prefix, or open it from FL's browser |
| Plugin scan finds nothing | Plugin installed outside the prefix | Reinstall it with `flstudio install`, then rescan |

Dropping the quiet default for one run is the first step for any of these:

```bash
WINEDEBUG=fixme+all flstudio 2>&1 | grep -i asio
```

---

## Why not Bottles or the Flatpak

The Flatpak build of Bottles runs in a sandbox that does not expose the PipeWire socket, so WineASIO cannot reach the graph and you are left with the ALSA shim and its latency. The nixpkgs `bottles` package has no such sandbox, but it still adds a runner layer for a single application and hides the Wine build from the flake.

The wrapper above is a single module, pins Wine, WineASIO and the graph period in one place, and keeps the two workarounds this setup needs in version control.
