#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

REPO="Fluorouacil/epochs-of-arcana-pack"
PACK_URL="https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml"
BOOTSTRAP_URL="https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar"

mkdir -p mods
rm -f "mods/bettercombat-forge-1.9.0+1.20.1.jar" "mods/player-animation-lib-forge-1.0.2-rc1+1.20.jar" "mods/TC4Continuation.ThaumcraftUpdater-1.0.jar"
rm -rf ".thaumcraftupdater" "config/thaumcraftupdater.toml"

if command -v python3 >/dev/null 2>&1; then
  python3 - "$REPO" <<'PY'
import hashlib, json, sys, time, urllib.parse, urllib.request
from pathlib import Path

repo = sys.argv[1]
ua = {"User-Agent": "EpochsOfArcanaServerUpdater/2.0"}
root = Path.cwd()

def fetch_bytes(url: str, timeout: int = 120) -> bytes:
    req = urllib.request.Request(url, headers=ua)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()

ref = "main"
bust = f"?t={int(time.time())}"
try:
    c = json.loads(fetch_bytes(f"https://api.github.com/repos/{repo}/commits/main", 15).decode("utf-8"))
    sha = c.get("sha", "")
    if len(sha) == 40:
        ref = sha
        bust = ""
except Exception:
    pass

manifest = json.loads(fetch_bytes(f"https://raw.githubusercontent.com/{repo}/{ref}/pack-manifest.json{bust}", 30).decode("utf-8"))
entries = [e for e in manifest["files"] if e.get("side") == "both"]

current_paths = set()
updated = 0
ok = 0
removed = 0

for e in entries:
    rel = e["path"]
    current_paths.add(rel)
    expected = e["sha256"].lower()
    dest = root / rel
    if dest.is_file() and hashlib.sha256(dest.read_bytes()).hexdigest().lower() == expected:
        ok += 1
        continue
    dest.parent.mkdir(parents=True, exist_ok=True)
    if e.get("source") == "url" and e.get("url"):
        url = e["url"]
    else:
        enc = "/".join(urllib.parse.quote(seg, safe="") for seg in rel.split("/"))
        url = f"https://raw.githubusercontent.com/{repo}/{ref}/{enc}{bust}"
    print(f"  [SYNC] {rel}")
    data = fetch_bytes(url, 180)
    got = hashlib.sha256(data).hexdigest().lower()
    if got != expected:
        raise SystemExit(f"SHA-256 mismatch for {rel}: expected {expected}, got {got}")
    tmp = dest.with_suffix(dest.suffix + ".part")
    tmp.write_bytes(data)
    tmp.replace(dest)
    updated += 1

state_file = root / ".epochs-sync-state.json"
if state_file.is_file():
    try:
        prev = json.loads(state_file.read_text(encoding="utf-8"))
        for old_rel in prev.get("files", []):
            if old_rel not in current_paths:
                old_path = root / old_rel
                if old_path.is_file():
                    old_path.unlink()
                    print(f"  [DEL] {old_rel}")
                    removed += 1
    except Exception:
        pass

state_file.write_text(json.dumps({"format": 1, "commit": ref, "side": "server", "files": sorted(current_paths)}, indent=2), encoding="utf-8")
print(f"[OK] Server updated ({ref[:7]}): updated={updated}, ok={ok}, removed={removed} (world/ and server.properties preserved).")
PY
  exit 0
fi

# Fallback to packwiz-installer-bootstrap if python3 is unavailable
if [[ ! -f "packwiz-installer-bootstrap.jar" ]]; then
  echo "[DL] Downloading packwiz-installer-bootstrap.jar..."
  curl -fL --retry 3 --retry-delay 2 -A "EpochsOfArcanaServerUpdater/1.0" -o "packwiz-installer-bootstrap.jar.part" "$BOOTSTRAP_URL"
  mv -f "packwiz-installer-bootstrap.jar.part" "packwiz-installer-bootstrap.jar"
fi

JAVA_CMD="${JAVA_BIN:-}"
if [[ -z "$JAVA_CMD" ]]; then
  local_java="$(find ".jre" -type f -name java 2>/dev/null | head -n 1 || true)"
  if [[ -n "$local_java" && -x "$local_java" ]]; then
    JAVA_CMD="$local_java"
  elif command -v java >/dev/null 2>&1; then
    JAVA_CMD="$(command -v java)"
  else
    echo "[ERROR] Neither python3 nor Java found." >&2
    exit 1
  fi
fi

echo "[SYNC] Updating server from $PACK_URL..."
"$JAVA_CMD" -jar packwiz-installer-bootstrap.jar -g -s server "$PACK_URL"
echo "[OK] Server updated (world/ and server.properties preserved)."
