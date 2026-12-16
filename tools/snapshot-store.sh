#!/bin/zsh
# [X-display-plug-store] Experiment tool: copies macOS's wallpaper store
# (read only) every time it changes, so each write can be lined up with
# plugs and unplugs (Phases' diagnostics log the screen changes).
# Usage: tools/snapshot-store.sh [output folder]   (Ctrl-C to stop)
set -u
store="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist"
out="${1:-$HOME/Library/Logs/PhasesExperiments/X-display-plug-store}"
mkdir -p "$out"
last=""
echo "snapshots -> $out"
while true; do
  m=$(stat -f %Fm "$store" 2>/dev/null)
  if [[ -n "$m" && "$m" != "$last" ]]; then
    ts=$(date +%Y%m%d-%H%M%S).$(perl -MTime::HiRes=time -e 'printf "%03d", (time*1000)%1000')
    cp "$store" "$out/Index-$ts.plist" && echo "$ts store written (mtime $m)" | tee -a "$out/events.log"
    last="$m"
  fi
  sleep 0.1
done
