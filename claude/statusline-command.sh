#!/bin/sh
input=$(cat)

eval $(echo "$input" | jq -r '
  "cwd=\(.cwd)",
  "used=\(.context_window.used_percentage // "")",
  "duration_ms=\(.cost.total_duration_ms // "")",
  "added=\(.cost.total_lines_added // "")",
  "removed=\(.cost.total_lines_removed // "")",
  "five_hour=\(.rate_limits.five_hour.used_percentage // "")",
  "seven_day=\(.rate_limits.seven_day.used_percentage // "")"
')

dir=$(basename "$cwd")
branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null)

# Build output
out=$(printf '\033[36m%s\033[0m' "$dir")
[ -n "$branch" ] && out="$out $(printf '\033[31m%s\033[0m' "$branch")"
if [ -n "$duration_ms" ]; then
  total_secs=$((duration_ms / 1000))
  hours=$((total_secs / 3600))
  mins=$(((total_secs % 3600) / 60))
  secs=$((total_secs % 60))
  if [ "$hours" -gt 0 ]; then
    time_str=$(printf '%dh%dm%ds' "$hours" "$mins" "$secs")
  else
    time_str=$(printf '%dm%ds' "$mins" "$secs")
  fi
  out="$out $(printf '\033[30m%s\033[0m' "$time_str")"
fi
[ -n "$used" ] && out="$out $(printf '\033[33mctx:%.0f%%\033[0m' "$used")"
[ -n "$five_hour" ] && out="$out $(printf '\033[34m5h:%.0f%%\033[0m' "$five_hour")"
[ -n "$seven_day" ] && out="$out $(printf '\033[35m7d:%.0f%%\033[0m' "$seven_day")"
[ -n "$added" ] && out="$out $(printf '\033[32m+%s\033[0m' "$added")"
[ -n "$removed" ] && out="$out $(printf '\033[31m-%s\033[0m' "$removed")"

printf '%s' "$out"
