#!/usr/bin/env sh
# Builds src/ with Rojo and drops the model into Roblox Studio's content folder,
# so an Edit-mode script can load it with game:GetObjects("rbxasset://fav_code.rbxm").
# Used by Claude through the Studio MCP (the Studio blocks localhost HTTP, so `rojo serve`
# needs a manual Connect click). With the Rojo plugin connected, `rojo serve` is the normal path.
set -e
cd "$(dirname "$0")/.."
studio=""
for d in "$LOCALAPPDATA"/Roblox/Versions/*/; do
  [ -f "$d/RobloxStudioBeta.exe" ] && studio="$d"
done
[ -n "$studio" ] || { echo "Roblox Studio not found" >&2; exit 1; }
rojo build tools/studio-model.project.json -o "$studio/content/fav_code.rbxm"
