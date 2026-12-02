#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

PACK_URL="https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml"
BOOTSTRAP_URL="https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar"

mkdir -p mods
rm -f "mods/bettercombat-forge-1.9.0+1.20.1.jar" "mods/player-animation-lib-forge-1.0.2-rc1+1.20.jar" "mods/TC4Continuation.ThaumcraftUpdater-1.0.jar"
rm -rf ".thaumcraftupdater" "config/thaumcraftupdater.toml"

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
    echo "[ERROR] Java not found." >&2
    exit 1
  fi
fi

echo "[SYNC] Updating server from $PACK_URL..."
"$JAVA_CMD" -jar packwiz-installer-bootstrap.jar -g -s server "$PACK_URL"
echo "[OK] Server updated (world/ and server.properties preserved)."
