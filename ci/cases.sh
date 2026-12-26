# set-again is the bug; kept never removes the bar; new-bar is the workaround; the -rtl ones change FlowDirection afterwards
cases="kept set-again new-bar kept-rtl set-again-rtl new-bar-rtl"

# report <platform> <case> <log>
report() {
    local platform="$1" case="$2" log="$3"
    grep -a "TITLEBARREPRO" "$log"
    for state in active inactive; do
        picture="results/$platform-$case-$state.png"
        [ -f "$picture" ] && echo "MEASURE $platform case=$case state=$state $(python3 ci/measure.py "$picture" "$log" "$case")" | tee -a "results/$platform-results.txt"
    done
    python3 ci/check.py "$platform" "$case" "$log" | tee -a "results/$platform-results.txt"
    return "${PIPESTATUS[0]}"
}
