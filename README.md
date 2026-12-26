# Filegram

Disk space analyzer with an interactive treemap and a built-in terminal interface.
Filegram scans a directory tree and visualizes disk usage as a map of bricks, helping
to find what takes up space.

Built with [Rust](https://www.rust-lang.org/), [iced](https://iced.rs/) (GUI) and
[ratatui](https://ratatui.rs/) (terminal UI).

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
- **Terminal mode** — interactive `ncdu`-style TUI plus scriptable table, tree
  and JSON reports, built into the same binary. Opens automatically when no
  graphical desktop shell is available, or on demand with `--cli`.
- **MCP server for AI agents** — `filegram --mcp` exposes scanning, treemap
  bricks, largest files, disk usage, open/reveal, trash and settings over the
  Model Context Protocol (stdio). Also handy for black-box functional testing
  without a display.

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

## Terminal mode (CLI / TUI)

> Full CLI + MCP reference with examples and functional-testing guide:
> **[docs/cli-and-mcp.md](docs/cli-and-mcp.md)**

The `filegram` binary runs in one of two modes:

- **GUI mode** — the default when a graphical desktop session is available
  (on Linux: `WAYLAND_DISPLAY` or `DISPLAY` is set). If a directory path is
  passed as an argument, the window opens and starts scanning it.
- **Terminal mode** — used automatically when there is no graphical shell
  (for example, an SSH session or a Linux virtual console without
  `WAYLAND_DISPLAY`/`DISPLAY`), or forced with `--cli` even when a GUI desktop
  is present. Terminal mode opens the interactive TUI when both stdin and
  stdout are terminals, and prints a one-off report otherwise.

Report-specific flags (`--json`, `--tree`, `--no-tui`, `--depth`, `disks`,
`--exclude-hidden`, `--no-color`, non-default `--top`/`--sort`) also select
terminal mode automatically so scripts never open a window.

```sh
# Interactive TUI for the current directory, even on a desktop machine
filegram --cli

# TUI for a specific directory
filegram --cli /path/to/dir

# One-off summary table (top 30 entries, sorted by size)
filegram --cli --no-tui /path/to/dir

# Recursive tree and JSON output
filegram --tree --depth 2 -n 10 /path/to/dir
filegram --json --depth 2 /path/to/dir

# Sort, hidden files, colors
filegram --cli --sort name --exclude-hidden --no-color

# Mounted volumes and free space
filegram disks
filegram disks --json
```

| Flag | Description |
|------|-------------|
| `--cli` | Force terminal mode (TUI on a tty, report otherwise) even with a GUI shell |
| `-n, --top <N>` | Maximum entries shown per directory in reports (default: 30) |
| `-d, --depth <N>` | Maximum child depth in report/JSON (implies non-TUI) |
| `--tree` | Hierarchical tree report (implies non-TUI) |
| `--json` | JSON report (implies non-TUI) |
| `--no-tui` | One-off text table instead of the interactive TUI |
| `-s, --sort <size\|name\|files>` | Sort order (default: `size`) |
| `--exclude-hidden` | Skip dot-files and dot-directories during scan |
| `--no-color` | Disable ANSI colors in text reports |

In the TUI, `Tab` switches between **List** and **Bricks** (treemap) views:

| Key | Action |
|-----|--------|
| `Tab` | Switch view: list ↔ bricks |
| `↑`/`↓`, `j`/`k`, `PgUp`/`PgDn`, `g`/`G` | Move selection (spatial movement between bricks in Bricks view) |
| `Enter` (or `→`/`l` in List) | Open selected directory (or `../`) |
| `←`, `Backspace`, `Ctrl+H`, `u` | Go to parent directory |
| `s` | Cycle sort: size → name → files |
| `.` | Toggle hidden dot-files |
| `r` | Rescan current directory |
| `o` | Reveal selected item in the OS file manager |
| `q`, `Esc`, `Ctrl+C` | Quit |

## MCP server (for AI agents)

[![Filegram MCP server – quality and maintenance score on Glama](https://glama.ai/mcp/servers/filegram/filegram-desktop/badges/score.svg)](https://glama.ai/mcp/servers/filegram/filegram-desktop)

See **[docs/cli-and-mcp.md](docs/cli-and-mcp.md)** for full tool
parameters, JSON-RPC wire examples, response schemas and a ready-to-run Python functional-test script.

Filegram is listed in the [Glama MCP directory](https://glama.ai/mcp/servers/filegram/filegram-desktop):
browse the server's tools and check its quality score, or test it online using the
[MCP Inspector](https://glama.ai/mcp/inspector).

Filegram is published on the **Official MCP Registry** as `io.github.filegram/filegram` and packaged
as a cross-platform **MCPB bundle** (`filegram-<version>.mcpb` attached to each GitHub Release from 0.2.14
onwards, with `platform_overrides` selecting the right Linux/macOS/Windows binary). A root `Dockerfile`
also runs the stdio server in a container:

```json
{
  "mcpServers": {
    "filegram": {
      "command": "docker",
      "args": ["run", "-i", "--rm", "-v", "/home:/home", "filegram-mcp"]
    }
  }
}
```

Build the image from the repo root first with `docker build -t filegram-mcp .`, and pass `-v <host-path>:<container-path>` mounts in `args` for directories you want scanned inside the container.

Filegram can run as a [Model Context Protocol](https://modelcontextprotocol.io/)
server over stdio (newline-delimited JSON-RPC 2.0). In this mode it never opens a
window, even when `DISPLAY`/`WAYLAND_DISPLAY` is set, and never writes non-JSON
output to stdout. Telemetry and update checks are disabled in MCP mode.

### Client configuration

Add to your MCP client config (Claude Desktop, Cursor, Kimi Code, etc.):

```json
{
  "mcpServers": {
    "filegram": {
      "command": "filegram",
      "args": ["--mcp"]
    }
  }
}
```

Use the absolute path to the binary if `filegram` is not on `PATH` (for example
`/Applications/Filegram.app/Contents/MacOS/filegram` on macOS). For Claude Code:

```sh
claude mcp add filegram -- /path/to/filegram --mcp
```

### Tools

After `scan`, the directory tree is cached in the MCP server process, so agents
can drill down into bricks repeatedly without rescanning the disk.

| Tool | What it does | Main arguments |
|------|--------------|----------------|
| `scan` | Parallel scan of a directory; caches the tree and returns summary, volume usage and child bricks | `path` (default `.`), `top` (30), `depth` (1), `sort` (`size`/`name`/`files`), `exclude_hidden` |
| `rescan` | Rescans the cached root (or a new `path`) and refreshes the cache | `path`, `top`, `depth`, `sort`, `exclude_hidden` |
| `bricks` | Lists child bricks of a cached node without rescanning; pagination and optional treemap rectangles | `node_id` or `path` (default: root), `top` (30), `offset` (0), `depth` (1), `sort`, `show_hidden`, `layout` (`{width, height, min_row_height?}`) |
| `largest_files` | Top N largest individual files in the whole cached tree or a subtree | `top` (50), `min_size_bytes`, `node_id`/`path`, `show_hidden` |
| `disks` | Mounted volumes/drives with total, used and free space | — |
| `open` | Opens an item in the OS default app or reveals it in the file manager | `node_id` or `path`, `reveal` (false), `dry_run` (false — validate only) |
| `trash` | Moves an item to the OS trash with confirmation preview | `node_id` or `path`, `confirm` (false = preview only) |
| `settings` | Reads or updates persisted theme and language | `theme` (`light`/`dark`/`system`), `lang` (tag or `system`) |

Each brick contains `node_id`, `name`, `path`, `is_dir`, `size_bytes`,
`size_human`, `files` (files in subtree), `percent_of_parent`, `percent_of_root`
and optional nested `children` and `rect`. Successful calls return both
`structuredContent` (machine-readable JSON) and a readable text summary in
`content` for clients that only read text.

Safety details for agents and functional tests:

- `trash` with default `confirm: false` only returns a preview and never deletes;
  pass `confirm: true` to actually move to trash. After a confirmed trash the
  cached tree and summary are updated in place (removable again via `bricks`).
  The scan root itself cannot be trashed.
- `open` supports `dry_run: true` (verifies the target exists and returns the
  planned action without launching anything). `settings` changes the persisted
  theme (`light`/`dark`/`system`) and language (`lang` tag or `system`).

### Functional testing via MCP

`tests/mcp.rs` exercises the real binary end-to-end over stdio (`initialize`,
`ping`, `tools/list`, every tool's success and error paths, `trash` confirmation
and cache update, `settings` persistence, malformed JSON recovery and shutdown)
with fake `DISPLAY`/`WAYLAND_DISPLAY` values, proving MCP never needs a display:

```sh
cargo test --test mcp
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
