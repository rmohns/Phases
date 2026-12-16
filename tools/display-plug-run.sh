#!/bin/zsh
# [X-display-plug-store] One run of the display plug experiment:
# diagnostics on, installed Phases quit, store snapshots started, the newest
# Debug build launched. Press Return when done: everything stops, the
# diagnostics log is saved beside the snapshots, and the installed Phases
# comes back with diagnostics off.
# Usage: tools/display-plug-run.sh [path/to/Phases.app]
set -u
here=${0:A:h}
builds="$HOME/Library/Bitrig/Users/20692/Builds.noindex/ecd0db30-b411-4419-8736-9fe3d1c96268/Apps/Debug/Phases.app"
# Newest by folder name (a millisecond timestamp): the inner Phases.app keeps
# an old modification date, so sorting by date picked a stale build (run 2).
app="${1:-$(ls -d "$builds"/*/Phases.app 2>/dev/null | sort | tail -1)}"
[[ -d "$app" ]] || { echo "no Debug build found; pass its path"; exit 1; }
build=$(defaults read "$app/Contents/Info.plist" CFBundleVersion)
echo "build number $build (spec draft must match)"
run="$HOME/Library/Logs/PhasesExperiments/X-display-plug-store/run-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$run"
echo "build: $app ($build)" | tee "$run/run.txt"

defaults write com.robertmohns.phases PhasesDiagnostics -bool true
osascript -e 'tell application id "com.robertmohns.phases" to quit' 2>/dev/null
while pgrep -x Phases >/dev/null; do sleep 0.5; done

"$here/snapshot-store.sh" "$run" &
snap=$!
start=$(date '+%Y-%m-%d %H:%M:%S')
open -n "$app"
echo "started $start"
echo
echo "Now: make sure Phases isn't paused, then unplug/replug per"
echo "docs/experiments/X-display-plug-store.md \"Procedure\". Wait 15 s between steps."
echo "Note the time of each plug here (type a note + Return), or a blank Return to finish."
while true; do
  read -r note
  [[ -z "$note" ]] && break
  echo "$(date +%H:%M:%S) note: $note" | tee -a "$run/events.log"
done

kill $snap 2>/dev/null
osascript -e 'tell application id "com.robertmohns.phases" to quit' 2>/dev/null
while pgrep -x Phases >/dev/null; do sleep 0.5; done
/usr/bin/log show --start "$start" --style compact --predicate 'subsystem == "PhasesDiag"' > "$run/diagnostics.log"
defaults write com.robertmohns.phases PhasesDiagnostics -bool false
open /Applications/Phases.app
echo "saved to $run ($(ls "$run" | grep -c plist) store snapshots, $(wc -l < "$run/diagnostics.log") log lines)"
