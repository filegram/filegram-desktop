# Filegram

Disk space analyzer with an interactive treemap. Filegram scans a directory
tree and visualizes disk usage as a map of bricks, helping to find what takes
up space.

Built with [Rust](https://www.rust-lang.org/) and [iced](https://iced.rs/).

![Filegram treemap view](assets/app-mockup.svg)

## Features

- **Interactive treemap** — files and folders are rendered as bricks sized
  proportionally to their disk usage, laid out with a golden-ratio strip
  algorithm; small leftovers are aggregated into a single "rest" brick.
- **Fast parallel scanning** — directory traversal is parallelized with
  [rayon](https://crates.io/crates/rayon); scans can be cancelled at any time.
- **Navigation** — click a folder brick to dive in, go back up, or rescan the
  current directory in place.
- **File actions** — reveal a file in the system file manager or move it to
  the trash (with confirmation) right from the map.
- **Scan history** — recently scanned paths are remembered and offered in the
  path input.
- **Light and dark themes** — follows the system theme automatically.
- **Anonymous usage statistics** — off until you allow it on Flatpak and Snap,
  on by default elsewhere, and switchable from the start screen at any time.
  Paths and file names are never reported; see [PRIVACY.md](PRIVACY.md).

## Installation

Pre-built binaries are published to the rolling
[latest release](https://github.com/filegram/filegram-desktop/releases/tag/latest):

- **Windows** — x86_64 and i686 (32-bit) executables.
- **macOS** — universal (Intel + Apple Silicon) `.app` bundle in a `.dmg`.
- **Linux (x86_64)** — `.deb`, `.rpm` and AppImage packages, plus a plain binary.

Filegram is also listed in the [AppImageHub catalog](https://appimage.github.io/Filegram/).

For other platforms, build from source below.

### macOS (Homebrew)

Filegram is also available as a [Homebrew](https://brew.sh) cask:

```sh
brew install --cask filegram/tap/filegram
```

### Windows (winget)

```powershell
winget install --id Filegram.FilegramDesktop -e
```

### Windows (Scoop)

Filegram is also available via [Scoop](https://scoop.sh):

```powershell
scoop bucket add filegram https://github.com/filegram/scoop-bucket
scoop install filegram
```

### Windows (Chocolatey)

```powershell
choco install filegram
```

### Linux (Snap)

Filegram is also available on the [Snap Store](https://snapcraft.io/filegram)
for Ubuntu and other distributions with snapd:

```sh
sudo snap install filegram
```

The snap is strictly confined, so it can scan your home directory and any
mounted drive. Use the .deb, the AppImage or the Flatpak to scan system paths
such as `/usr` or `/var`.

### Linux (Fedora COPR)

Filegram is also available for Fedora 43, 44, and 45 from
[stan220mail/filegram](https://copr.fedorainfracloud.org/coprs/stan220mail/filegram/):

```sh
sudo dnf copr enable stan220mail/filegram
sudo dnf install filegram
```

### Linux (Flatpak)

A single-file Flatpak bundle is attached to every release. Download
`filegram-linux-x86_64.flatpak` from the
[latest release](https://github.com/filegram/filegram-desktop/releases/latest)
and install with:

```sh
flatpak install --user filegram-linux-x86_64.flatpak
flatpak run io.github.filegram.Filegram
```

## Building from source

Requires Rust 1.88 or newer.

```sh
cargo build --release
```

The binary is produced at `target/release/filegram`
(`target\release\filegram.exe` on Windows).

On Linux you may need development packages for the windowing stack
(X11/Wayland) — see [.github/workflows/build.yml](.github/workflows/build.yml)
for the exact list used in CI.

### Running tests

```sh
cargo test
```

## License

[MIT](LICENSE)
