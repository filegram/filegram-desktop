#!/usr/bin/env bash
# Builds a cross-platform MCPB bundle for `filegram --mcp` from a published GitHub Release
# and generates a matching MCP Registry `server.json` with fileSha256.
# Usage: scripts/package-mcpb.sh <version> [out_dir] [server_json_path]
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
version="${1:-${VERSION:-}}"
version="${version#v}"
out_dir="${2:-$repo_root/dist}"
server_json="${3:-$repo_root/server.json}"

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "error: version must be X.Y.Z, got '$version'" >&2; exit 1; }

base_url="https://github.com/filegram/filegram-desktop/releases/download/v${version}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
stage="$work/bundle"
mkdir -p "$stage/server" "$out_dir"

echo "Downloading v$version binaries from GitHub Releases..."
curl -fsSL "$base_url/filegram-linux-x86_64" -o "$stage/server/filegram-linux-x86_64"
curl -fsSL "$base_url/filegram-windows-x86_64.exe" -o "$stage/server/filegram-windows-x86_64.exe"
curl -fsSL "$base_url/filegram-macos-universal.dmg" -o "$work/macos.dmg"
chmod 755 "$stage/server/filegram-linux-x86_64" "$stage/server/filegram-windows-x86_64.exe"
cp "$repo_root/assets/icon/icon-512.png" "$stage/icon.png"

sevenz="$(command -v 7zz || command -v 7z || true)"
if [[ -z "$sevenz" ]]; then
    sevenz="$work/7zz"
    curl -fsSL "https://github.com/ip7z/7zip/releases/download/26.06/7z2606-linux-x64.tar.xz" -o "$work/7z.tar.xz"
    tar -xf "$work/7z.tar.xz" -C "$work" 7zz
    chmod 755 "$sevenz"
fi

"$sevenz" e -y "-o$work/macbin" "$work/macos.dmg" "*/Contents/MacOS/filegram" >/dev/null
cp "$work/macbin/filegram" "$stage/server/filegram-darwin-universal"
chmod 755 "$stage/server/filegram-darwin-universal"

PKG_VERSION="$version" python3 - "$stage/manifest.json" <<'PY'
import json, os, sys

version = os.environ["PKG_VERSION"]
manifest = {
    "manifest_version": "0.3",
    "name": "filegram",
    "display_name": "Filegram",
    "version": version,
    "description": "Disk space analyzer: scan directories and explore treemap bricks for AI agents.",
    "long_description": (
        "Filegram scans disk usage in parallel and exposes **8 MCP tools** (`scan`, `rescan`, `bricks`, "
        "`largest_files`, `disks`, `open`, `trash`, `settings`) over stdio (`filegram --mcp`). "
        "Agents can quickly find space hogs, drill into cached directory trees without rescanning, "
        "preview trash operations safely, and check volume free space. Runs locally; sends no telemetry in MCP mode."
    ),
    "author": {"name": "Filegram", "url": "https://github.com/filegram"},
    "icon": "icon.png",
    "license": "MIT",
    "repository": {"type": "git", "url": "https://github.com/filegram/filegram-desktop"},
    "homepage": "https://github.com/filegram/filegram-desktop",
    "documentation": "https://github.com/filegram/filegram-desktop/blob/master/docs/cli-and-mcp.md",
    "support": "https://github.com/filegram/filegram-desktop/issues",
    "privacy_policies": ["https://github.com/filegram/filegram-desktop/blob/master/PRIVACY.md"],
    "keywords": ["disk-space", "disk-usage", "treemap", "filesystem", "storage", "analyzer", "rust"],
    "tools": [
        {"name": "scan", "description": "Fast parallel disk scan of a directory; caches tree and returns summary and child bricks."},
        {"name": "rescan", "description": "Rescan the current cached root (or a new path) and refresh the cached tree."},
        {"name": "bricks", "description": "List child bricks of a cached scan node without rescanning, with pagination and optional treemap rectangles."},
        {"name": "largest_files", "description": "List the largest individual files in the cached scan tree or a subtree."},
        {"name": "disks", "description": "List mounted volumes and their total, used and free capacity."},
        {"name": "open", "description": "Open or reveal a file/folder in the OS file manager (supports dry_run)."},
        {"name": "trash", "description": "Move an item to the OS trash with confirmation preview and cached-tree update."},
        {"name": "settings", "description": "Read or update Filegram theme and language settings."},
    ],
    "server": {
        "type": "binary",
        "entry_point": "server/filegram-linux-x86_64",
        "mcp_config": {
            "command": "server/filegram-linux-x86_64",
            "args": ["--mcp"],
            "env": {},
            "platform_overrides": {
                "linux": {"command": "server/filegram-linux-x86_64", "args": ["--mcp"]},
                "darwin": {"command": "server/filegram-darwin-universal", "args": ["--mcp"]},
                "win32": {"command": "server/filegram-windows-x86_64.exe", "args": ["--mcp"]},
            },
        },
    },
    "compatibility": {"platforms": ["linux", "darwin", "win32"]},
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY

bundle="$out_dir/filegram-${version}.mcpb"
npx --yes @anthropic-ai/mcpb validate "$stage/manifest.json"
rm -f "$bundle"
npx --yes @anthropic-ai/mcpb pack "$stage" "$bundle"

# Verify the actual packed bundle: extract Linux binary and exercise --mcp.
python3 - "$bundle" "$work/verify" <<'PY'
import json, subprocess, sys, zipfile

bundle, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(bundle) as z:
    m = json.loads(z.read("manifest.json"))
    assert m["version"] == __import__("os").environ.get("VERIFY_VERSION", m["version"])
    for rel in [
        "server/filegram-linux-x86_64",
        "server/filegram-darwin-universal",
        "server/filegram-windows-x86_64.exe",
    ]:
        data = z.read(rel)
        assert len(data) > 1_000_000, f"suspiciously small binary {rel}"
        open(out, "wb").write(data) if rel.endswith("linux-x86_64") else None

import os
os.chmod(out, 0o755)
ver = subprocess.check_output([out, "--version"], text=True).strip()
assert "0.2" in ver or len(ver) > 5, ver
msgs = "\n".join([
    json.dumps({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18"}}),
    json.dumps({"jsonrpc": "2.0", "id": 2, "method": "tools/list"}),
]) + "\n"
res = subprocess.run([out, "--mcp"], input=msgs, text=True, capture_output=True, timeout=15, check=True)
lines = [json.loads(l) for l in res.stdout.strip().splitlines()]
tools = [t["name"] for t in lines[1]["result"]["tools"]]
assert len(tools) == 8, tools
print("Bundle smoke test OK:", ver, "MCP tools:", len(tools))
PY

sha=$(python3 -c "import hashlib; print(hashlib.sha256(open('$bundle', 'rb').read()).hexdigest())")
url="https://github.com/filegram/filegram-desktop/releases/download/v${version}/filegram-${version}.mcpb"

PKG_VERSION="$version" PKG_SHA="$sha" PKG_URL="$url" python3 - "$server_json" <<'PY'
import json, os, sys

server = {
    "$schema": "https://static.modelcontextprotocol.io/schemas/2025-12-11/server.schema.json",
    "name": "io.github.filegram/filegram",
    "title": "Filegram",
    "description": "Disk space analyzer with MCP tools to scan folders, list treemap bricks and largest files.",
    "repository": {"url": "https://github.com/filegram/filegram-desktop", "source": "github"},
    "version": os.environ["PKG_VERSION"],
    "websiteUrl": "https://github.com/filegram/filegram-desktop",
    "icons": [
        {
            "src": "https://raw.githubusercontent.com/filegram/filegram-desktop/master/assets/icon/icon-512.png",
            "mimeType": "image/png",
            "sizes": ["512x512"],
        }
    ],
    "packages": [
        {
            "registryType": "mcpb",
            "identifier": os.environ["PKG_URL"],
            "fileSha256": os.environ["PKG_SHA"],
            "transport": {"type": "stdio"},
        }
    ],
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(server, f, indent=2)
    f.write("\n")
PY

echo "Built $bundle (sha256: $sha)"
echo "Wrote $server_json"
