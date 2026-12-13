cd "$(dirname "$0")"
K="$(cd ../.. && pwd -W 2>/dev/null || pwd)"
[ -f sig.lua ] || python sig.py
[ -f metrics.lua ] || python metrics.py
s=$1; shift; lua $s "$K" "$@" 2>&1 | head -${LINES_MAX:-70}
