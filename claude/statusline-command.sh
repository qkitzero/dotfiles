#!/bin/sh
input=$(cat)

cwd=$(echo "$input" | jq -r '.cwd')
dir=$(basename "$cwd")
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null)

# Build output
out=$(printf '\033[36m%s\033[0m' "$dir")
[ -n "$branch" ] && out="$out $(printf '\033[31m%s\033[0m' "$branch")"
[ -n "$used" ] && out="$out $(printf '\033[32mctx:%.0f%%\033[0m' "$used")"

five_hour=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_day=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
[ -n "$five_hour" ] && out="$out $(printf '\033[34m5h:%.0f%%\033[0m' "$five_hour")"
[ -n "$seven_day" ] && out="$out $(printf '\033[35m7d:%.0f%%\033[0m' "$seven_day")"

printf '%s' "$out"
