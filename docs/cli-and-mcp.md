# Filegram CLI, TUI and MCP server reference

Filegram ships everything in a **single binary** named `filegram` (`filegram.exe` on Windows):

- **GUI** — the interactive window (iced), opened by default on desktop systems.
- **Terminal mode** — an `ncdu`-style TUI (ratatui/crossterm) and scriptable table, tree and JSON reports.
- **MCP server** — a Model Context Protocol stdio server for AI agents and black-box functional tests.

## Contents

- [Choosing the mode](#choosing-the-mode)
- [Terminal CLI](#terminal-cli)
  - [Examples and real output](#examples-and-real-output)
  - [Exit codes](#exit-codes)
  - [Interactive TUI keys](#interactive-tui-keys)
- [MCP server (`--mcp`)](#mcp-server---mcp)
  - [Client setup](#client-setup)
  - [Protocol details](#protocol-details)
  - [Tools](#tools)
  - [Response shapes](#response-shapes)
  - [Real `scan` response example](#real-scan-response-example)
  - [Recommended agent workflow](#recommended-agent-workflow)
- [Functional testing via MCP](#functional-testing-via-mcp)

---

## Choosing the mode

Priority from highest to lowest:

1. `--telemetry-dump` prints the local telemetry state and exits immediately.
2. `--mcp` starts the MCP stdio server (never opens a window, never runs TUI, even with `DISPLAY` set).
3. `--cli` forces terminal mode even when a graphical desktop is available.
4. Report-specific flags or subcommands force terminal mode:
   `--json`, `--tree`, `--no-tui`, `-d/--depth`, `disks`, `--exclude-hidden`, `--no-color`,
   or non-default `-n/--top` (≠30) / `-s/--sort` (≠`size`).
5. Otherwise Filegram checks whether a graphical shell is available:
   - **Linux / BSD**: `WAYLAND_DISPLAY` or `DISPLAY` is set and non-empty → GUI; otherwise terminal mode.
   - **macOS**: GUI unless running over SSH (`SSH_TTY`/`SSH_CONNECTION` set) → terminal mode.
   - **Windows**: GUI unless running over SSH → terminal mode.

In **GUI mode** (`filegram /some/dir`) a directory passed as `[PATH]` opens the window and starts scanning it.

In **terminal mode** the binary chooses between TUI and a one-off report:

- Interactive TUI runs only when **both** stdin and stdout are terminals and none of
  `--no-tui`, `--json`, `--tree`, `--depth` is set.
- Otherwise it runs a one-off report (so `filegram | cat` or an SSH command without a tty never hangs on raw mode).

The variables `FILEGRAM_SMOKE` and `FILEGRAM_FUNCTIONAL_TEST` force GUI mode for CI window tests
(unless `--cli` or `--mcp` is given).

---

## Terminal CLI

Full `--help` output:

```text
Filegram disk space analyzer (GUI on desktop, terminal without a graphical shell or with --cli)

Usage: filegram [OPTIONS] [PATH] [COMMAND]

Commands:
  disks  List mounted volumes and their capacity/usage
  help   Print this message or the help of the given subcommand(s)

Arguments:
  [PATH]  Directory to scan (defaults to the current directory in terminal mode)

Options:
      --cli             Force terminal mode (interactive TUI on a tty, report otherwise) even when a GUI shell exists
      --mcp             Run as a Model Context Protocol (MCP) stdio server for AI agents (JSON-RPC on stdin/stdout)
      --no-tui          Print a one-off report instead of launching the interactive TUI
      --json            Output JSON (implies terminal report mode)
      --tree            Print a recursive tree of directories and files (implies terminal report mode)
  -d, --depth <DEPTH>   Maximum depth of children included in report/JSON (table default: all direct entries; tree default: 3)
  -n, --top <TOP>       Maximum number of entries shown per directory in reports [default: 30]
  -s, --sort <SORT>     Sort order [default: size] [possible values: size, name, files]
      --exclude-hidden  Skip dot-files and dot-directories such as .git or .cache
      --no-color        Disable ANSI colors in text reports
  -h, --help            Print help
  -V, --version         Print version
```

### Examples and real output

```sh
# Open the GUI on a desktop; headless machines open a report or TUI automatically
filegram
filegram ~/Downloads

# Force interactive TUI on a desktop
filegram --cli ~/Downloads

# One-off report (no TUI even when run inside an interactive terminal)
filegram --cli --no-tui ~/Downloads

# Piping automatically disables TUI
filegram --cli ~/Downloads | head -n 20

# Tree report, max depth 2, top 10 entries per folder
filegram --tree --depth 2 -n 10 ~/Downloads

# JSON for scripts (implies terminal mode even without --cli)
filegram --json --depth 1 ~/Downloads

# Volumes
filegram disks
filegram disks --json
```

Sample table output (`filegram --cli --no-tui --no-color <dir>`):

```text
Filegram
Path:   /tmp/tmp.BXaz38ZN0w
Size:   141.0 KB in 3 files, 4 folders  (scanned in 0.00 s)

Sort: size

      SIZE       %  BAR                         FILES  NAME
  128.0 KB   90.8%  ██████████████████████░░        2  alpha/
    9.0 KB    6.4%  ██░░░░░░░░░░░░░░░░░░░░░░        1  .cache/
```

Sample `--json -d 1` output (pretty-printed JSON object with `summary` and `entries`):

```json
{
  "entries": [
    {
      "files": 2,
      "is_dir": true,
      "name": "alpha",
      "path": "/tmp/tmp.BXaz38ZN0w/alpha",
      "percent_of_parent": 90.8,
      "size_bytes": 131072,
      "size_human": "128.0 KB"
    }
  ],
  "summary": {
    "directories": 4,
    "elapsed_ms": 1,
    "files": 3,
    "partial": false,
    "path": "/tmp/tmp.BXaz38ZN0w",
    "size_bytes": 144384,
    "size_human": "141.0 KB"
  }
}
```

Scanning notes:

- Directory sizes include a nominal **4096-byte** directory entry size per directory (same as GUI).
- Symlinks and non-regular files are skipped; on Unix duplicate directories (device + inode) are deduplicated.
- Hidden dot-files are scanned unless `--exclude-hidden` is set. In TUI press `.` to toggle showing them.
- Progress is written to stderr only while stderr is a tty; stdout stays clean for piping.

### Exit codes

| Code | Meaning |
|------|---------|
| `0` | Success (including clean TUI quit and MCP server exit on `exit`/EOF) |
| `1` | Cannot resolve path, path does not exist, or TUI/runtime I/O failure |
| `2` | Path is not a directory, or invalid command-line flags (clap usage error) |

On Windows release builds (`windows_subsystem = "windows"`) CLI mode calls `AttachConsole`
so interactive TUI and direct console output work from `cmd` and PowerShell. PowerShell does not
block on GUI-subsystem executables by default — run `filegram --cli ... | Out-Host` if you want
PowerShell to wait for a report.

### Interactive TUI keys

| Key | Action |
|-----|--------|
| `Tab` | Switch view: **List** ↔ **Bricks** (treemap) |
| `↑`/`↓`, `j`/`k`, `PgUp`/`PgDn`, `g`/`G` | Move selection (arrow keys move spatially in Bricks view) |
| `Enter` (or `→`/`l` in List) | Open selected directory (or `../`) |
| `←`, `Backspace`, `Ctrl+H` (byte `0x08`), `u` | Go to parent directory |
| `s` | Cycle sort: size → name → files |
| `.` | Toggle hidden dot-files in view |
| `r` | Rescan current directory |
| `o` | Reveal selected item in the OS file manager |
| `q`, `Esc`, `Ctrl+C` | Quit |

---

## MCP server (`--mcp`)

### Client setup

Add to an MCP client's server configuration (Claude Desktop, Cursor, Windsurf, etc.):

```json
{
  "mcpServers": {
    "filegram": {
      "command": "/usr/local/bin/filegram",
      "args": ["--mcp"]
    }
  }
}
```

Use `filegram` as `command` if it is on the client's `PATH`. On macOS with the `.app` bundle use
`/Applications/Filegram.app/Contents/MacOS/filegram`; on Windows use the full path to `filegram.exe`
(MCP stdio uses pipes provided by the parent process and works with the GUI-subsystem executable).

Claude Code:

```sh
claude mcp add filegram -- /usr/local/bin/filegram --mcp
```

### Protocol details

- **Transport**: stdio, **newline-delimited JSON** (JSON-RPC 2.0 objects, one compact JSON object per line,
  `\n` terminated). Do not send `Content-Length:` headers — this is MCP stdio framing, not LSP framing.
  Responses are compact JSON on a single line and are flushed immediately after each response.
- **Versions**: supported `protocolVersion` values are `2024-11-05`, `2025-03-26`, `2025-06-18`.
  A supported client version is echoed; an unknown version falls back to `2025-06-18`.
- **Capabilities**: `{"tools": {"listChanged": false}}` — tools only (no resources/prompts).
  Tool list is static for the process lifetime.
- **Lifecycle**: client sends `initialize` → server responds → client sends `notifications/initialized`
  (no id → **no response**) → normal requests → `shutdown` (responds `null`) → `exit` notification
  (server exits with code 0 without responding). Closing stdin (EOF) also exits cleanly with code 0.
- **Errors**:
  - Malformed JSON line → JSON-RPC error `{"code": -32700, "message": "Parse error"}` with `id: null`; server keeps reading subsequent lines.
  - Unknown method → `-32601`. Unknown tool name in `tools/call` → `-32602`.
  - Invalid arguments, missing paths, missing cached scan or failed operations inside a valid tool call
    → normal JSON-RPC result of type **tool result** with `"isError": true` and the reason in
    `content[0].text` (no exception/crash; subsequent calls still work).
- **Isolation & privacy**: never opens a GUI window even if `DISPLAY`/`WAYLAND_DISPLAY` is set;
  never writes non-JSON text to stdout; runs **no telemetry** and **no update checks**. The only side
  effects happen when a tool is explicitly called (`open` with `dry_run=false`, `trash` with `confirm=true`,
  or `settings` changing theme/language).

### Tools

Eight tools are exposed:

| Tool | Purpose | Arguments (all optional unless noted) |
|------|---------|----------------------------------------|
| `scan` | Parallel scan; caches tree in server memory for subsequent calls | `path` (string, default `"."`), `top` (int, 1–2000, default 30), `depth` (int, 0–8, default 1), `sort` (`size`/`name`/`files`), `exclude_hidden` (bool, default false) |
| `rescan` | Re-scans cached root (or new `path`) and replaces cached tree | `path` (string), `top` (default 30), `depth` (default 1), `sort` (default: previous sort), `exclude_hidden` (default: previous scan setting) |
| `bricks` | Child bricks from cached tree, **no disk rescan** | `node_id` (int) **or** `path` (string) — omit both for cached root; `top` (default 30), `offset` (int, default 0), `depth` (default 1), `sort` (`size`), `show_hidden` (bool, default true), `layout` (`{width, height, min_row_height?}` in pixels) |
| `largest_files` | Largest individual files in cached tree or subtree, sorted by size descending | `top` (default 50), `min_size_bytes` (u64, default 0), `node_id` or `path` (default: cached root), `show_hidden` (default true) |
| `disks` | Mounted volumes and free/used space | none |
| `open` | Open with OS default app (`reveal: false`) or reveal in file manager (`reveal: true`) | `node_id` or `path` (one required), `reveal` (bool, default false), `dry_run` (bool, default false) |
| `trash` | Move item to OS trash with confirmation gate; updates cached tree on success | `node_id` or `path`, `confirm` (bool, default false) |
| `settings` | Read or persist theme and language settings (preserves telemetry setting) | `theme` (`"light"`, `"dark"`, `"system"` or `null`), `lang` (tag like `"ru-RU"` or `"system"`/`null`) |

Parameter notes:

- `scan`/`rescan` `depth`: `1` returns direct child bricks; `2` nests their children in each brick's
  `children` array; `0` returns no child list.
- `bricks` `layout`: when provided, computes Filegram's strip treemap rectangles for the **returned page**
  of bricks inside `(width, height)` and adds `"rect": {"x", "y", "width", "height"}` to each brick.
- `exclude_hidden` on `scan` skips dot-entries on disk during traversal (they are never in the cache).
  `show_hidden` on `bricks`/`largest_files` only filters entries already present in the cache.

### Response shapes

Every successful `tools/call` result has:

```json
{
  "content": [{ "type": "text", "text": "Human-readable summary and brick lines…" }],
  "structuredContent": { "...": "tool-specific JSON object described below" }
}
```

Tool-level errors have `"isError": true` and omit `structuredContent`.

**Brick object** (inside `bricks` array, or `files` array of `largest_files`):

| Field | Type | Meaning |
|-------|------|---------|
| `node_id` | integer | Index of node in cached tree arena — pass to `bricks`, `open`, `trash` |
| `name` | string | Entry name without trailing slash |
| `path` | string | Absolute path |
| `is_dir` | boolean | Directory flag |
| `size_bytes` | u64 | Subtree size (includes 4096-byte dir entries) |
| `size_human` | string | Formatted size, e.g. `"128.0 KB"` |
| `files` | u64 | File count in subtree (0 for plain files) |
| `percent_of_parent` | number | Share of immediate parent's size in % (rounded to 2 decimals) |
| `percent_of_root` | number | Share of scan/subtree root's size in % (2 decimals) |
| `children` | array | Present only when nested `depth` includes children |
| `rect` | object | Present only when `layout` was passed (`x`, `y`, `width`, `height`) |

**`scan` / `rescan` / `bricks` `structuredContent`**:
`path`, `parent_size_bytes`, `summary` (`path`, `size_bytes`, `size_human`, `files`,
`directories` (reachable count), `elapsed_ms`, `volume` (`total_bytes`, `used_bytes`,
`free_bytes`, `used_percent` or null)), `total_children`, `offset`, `truncated`
(true only if more children exist **after** `offset + shown`), `bricks`.

Other tools:

- `largest_files`: `{ "path": "...", "summary": {...}, "files": [Brick...] }`.
- `disks`: `{ "volumes": [{ "path", "label", "kind", "total_bytes", "used_bytes", "free_bytes", "used_percent" }] }`
  (`kind` is `internal`, `removable`, `network` or `optical`; usage fields omitted when unknown).
- `open`: `{ "ok": true, "dry_run": bool, "action": "open"|"reveal", "path": "..." }`.
- `trash` preview (`confirm: false`):
  `{ "trashed": false, "requires_confirmation": true, "target": {"path", "node_id"}, "hint": "..." }`.
- `trash` confirmed (`confirm: true`):
  `{ "trashed": true, "requires_confirmation": false, "path": "...", "summary": {...} }`
  (when the target belonged to the cached tree, it is removed from cached `children` and ancestor
  sizes/file counts are decremented via `FsTree::remove_child`).
- `settings`: `{ "theme": "system"|"light"|"dark", "lang": "ru-RU"|null, "system_lang": "en-US" }`.

### Real `scan` response example

Wire frame sent (one line; pretty-printed here for reading):

```json
{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"scan","arguments":{"path":"/data/proj","top":5}}}
```

Actual `result.structuredContent` from a fixture scan (real binary output):

```json
{
  "bricks": [
    {
      "files": 2,
      "is_dir": true,
      "name": "alpha",
      "node_id": 2,
      "path": "/tmp/tmp.BXaz38ZN0w/alpha",
      "percent_of_parent": 90.78,
      "percent_of_root": 90.78,
      "size_bytes": 131072,
      "size_human": "128.0 KB"
    },
    {
      "files": 1,
      "is_dir": true,
      "name": ".cache",
      "node_id": 1,
      "path": "/tmp/tmp.BXaz38ZN0w/.cache",
      "percent_of_parent": 6.38,
      "percent_of_root": 6.38,
      "size_bytes": 9216,
      "size_human": "9.0 KB"
    }
  ],
  "offset": 0,
  "parent_size_bytes": 144384,
  "path": "/tmp/tmp.BXaz38ZN0w",
  "summary": {
    "directories": 4,
    "elapsed_ms": 1,
    "files": 3,
    "path": "/tmp/tmp.BXaz38ZN0w",
    "size_bytes": 144384,
    "size_human": "141.0 KB",
    "volume": {
      "free_bytes": 34921758720,
      "total_bytes": 105089445888,
      "used_bytes": 70167687168,
      "used_percent": 66.77
    }
  },
  "total_children": 2,
  "truncated": false
}
```

### Recommended agent workflow

1. Call `scan` with `path` = target directory and `exclude_hidden: true` (if dot-caches are irrelevant).
   Keep `top` moderate (e.g. 20–50) to save context tokens.
2. Inspect the returned `bricks`: pick the largest directories and call `bricks` with their `node_id`
   and small `top` to drill down instantly without touching the disk.
3. Use `largest_files` with `top: 20` (and optionally `min_size_bytes`) to find specific huge files.
4. For cleanup candidates, first call `trash` without `confirm` to preview; only call `trash` with
   `confirm: true` after explicit user confirmation.

---

## Functional testing via MCP

MCP gives deterministic, headless functional testing of the real binary **without** Xvfb, mouse
coordinates or screenshot diffing:

- `open` supports `dry_run: true` to test path validation and action planning without launching apps.
- `trash` separates preview (`confirm: false`) from mutation (`confirm: true`). For hermetic tests run
  inside a temporary directory; on a machine with OS trash the `confirm: true` path really trashes a
  temporary file and updates cached counts. Set `XDG_CONFIG_HOME` (and `APPDATA` on Windows) to a
  temporary folder so `settings` tests never touch developer settings.
- Setting `DISPLAY`/`WAYLAND_DISPLAY` in the child environment and asserting responses on stdout
  verifies that MCP never tries to open a window.

The repo's own end-to-end suite (`tests/mcp.rs`) runs in normal `cargo test --locked` on CI:

```sh
cargo test --test mcp
```

Here is a minimal standalone client + functional check you can adapt (works with Python 3 stdlib):

```python
import json
import os
import subprocess
import tempfile

BINARY = os.environ.get("FILEGRAM_BIN", "./target/release/filegram")

def start_server():
    cfg = tempfile.TemporaryDirectory()
    env = dict(os.environ,
               XDG_CONFIG_HOME=cfg.name,  # isolate persisted settings
               DISPLAY=":99", WAYLAND_DISPLAY="wayland-fake")  # prove no GUI needed
    proc = subprocess.Popen(
        [BINARY, "--mcp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, env=env, text=True, bufsize=1,
    )
    return proc, cfg

def call(proc, rid, method, params=None):
    msg = {"jsonrpc": "2.0", "id": rid, "method": method}
    if params is not None:
        msg["params"] = params
    proc.stdin.write(json.dumps(msg) + "\n")
    proc.stdin.flush()
    line = proc.stdout.readline()  # server flushes each response immediately
    assert line, f"server closed stdout unexpectedly: {proc.stderr.read()}"
    resp = json.loads(line)
    assert resp["id"] == rid and "error" not in resp, resp
    return resp["result"]

work_tmp = tempfile.TemporaryDirectory()
cfg_tmp = None
proc = None
try:
    work = work_tmp.name
    os.makedirs(os.path.join(work, "sub"))
    with open(os.path.join(work, "big.bin"), "wb") as f:
        f.write(b"\0" * 20000)
    with open(os.path.join(work, "sub", "small.bin"), "wb") as f:
        f.write(b"\0" * 1000)

    proc, cfg_tmp = start_server()
    init = call(proc, 1, "initialize", {"protocolVersion": "2025-06-18"})
    assert init["serverInfo"]["name"] == "filegram"
    proc.stdin.write('{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
    proc.stdin.flush()

    scan = call(proc, 2, "tools/call", {"name": "scan", "arguments": {"path": work}})["structuredContent"]
    assert scan["summary"]["files"] == 2
    sub_id = next(b["node_id"] for b in scan["bricks"] if b["name"] == "sub")

    sub = call(proc, 3, "tools/call", {"name": "bricks", "arguments": {"node_id": sub_id}})["structuredContent"]
    assert sub["bricks"][0]["name"] == "small.bin"

    preview = call(proc, 4, "tools/call", {
        "name": "trash", "arguments": {"node_id": sub_id, "confirm": False},
    })["structuredContent"]
    assert preview["requires_confirmation"] and os.path.isdir(os.path.join(work, "sub"))

    call(proc, 5, "shutdown")
    proc.stdin.write('{"jsonrpc":"2.0","method":"exit"}\n')
    proc.stdin.flush()
    assert proc.wait(timeout=5) == 0
finally:
    if proc is not None and proc.poll() is None:
        proc.kill()
    if cfg_tmp is not None:
        cfg_tmp.cleanup()
    work_tmp.cleanup()
```
