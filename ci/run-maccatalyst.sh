#!/usr/bin/env bash
# For each case: a picture of the window while it is active, then while another app's window has deactivated it
set -u -o pipefail

mkdir -p results
tools=$(mktemp -d)
mkdir -p "$tools/OtherWindow.app/Contents/MacOS"
app=$(find "$PWD/bin/Release/net11.0-maccatalyst" -maxdepth 1 -name "*.app" | head -1)
[ -n "$app" ] || { echo "No app found."; exit 1; }
other="$tools/OtherWindow.app"
swiftc ci/other-window.swift -o "$other/Contents/MacOS/OtherWindow" || exit 1
swiftc ci/window-id.swift -o "$tools/window-id" || exit 1
cat > "$other/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>OtherWindow</string><key>CFBundleIdentifier</key><string>com.example.otherwindow</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>
PLIST

front_app() { lsappinfo info -only bundleid "$(lsappinfo front)" | tr -d '"'; }

# take_picture <name> <process id>
take_picture() {
    local window
    window=$("$tools/window-id" "$2")
    { [ -n "$window" ] && screencapture -x -o -l "$window" "results/$1.png" 2> /dev/null; } || { echo "No screen picture of $1."; return 1; }
}

source ci/cases.sh

failed=0
for case in $cases; do
    log="$PWD/results/maccatalyst-$case.log"
    : > "$log"
    # Or macOS may ask about reopening the windows of an earlier case
    open -n --env REPRO_CASE="$case" --stdout "$log.stdout" --stderr "$log" "$app" --args -ApplePersistenceIgnoreState YES
    for _ in $(seq 1 30); do
        sleep 2
        grep -aq "TITLEBARREPRO case=$case READY" "$log" && break
    done
    pid=$(pgrep -n -f "$app/Contents/MacOS/Repro")
    open "$app"
    sleep 3
    echo "front app while active: $(front_app)"
    take_picture "maccatalyst-$case-active" "$pid"

    open -n "$other"
    sleep 4
    echo "front app while inactive: $(front_app)"
    take_picture "maccatalyst-$case-inactive" "$pid"

    report maccatalyst "$case" "$log" || failed=1
    pkill -f "$other/Contents/MacOS/OtherWindow"
    kill "$pid"
    sleep 2
done

exit "$failed"
