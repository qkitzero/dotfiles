#!/bin/sh
input=$(cat)

eval $(echo "$input" | jq -r '
  "cwd=\(.cwd)",
  "used=\(.context_window.used_percentage // "")",
  "duration_ms=\(.cost.total_duration_ms // "")",
  "added=\(.cost.total_lines_added // "")",
  "removed=\(.cost.total_lines_removed // "")",
  "five_hour=\(.rate_limits.five_hour.used_percentage // "")",
  "five_hour_reset=\(.rate_limits.five_hour.resets_at // "")",
  "seven_day=\(.rate_limits.seven_day.used_percentage // "")",
  "seven_day_reset=\(.rate_limits.seven_day.resets_at // "")"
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
if [ -n "$five_hour" ]; then
  five_hour_str=$(printf '5h:%.0f%%' "$five_hour")
  if [ -n "$five_hour_reset" ]; then
    reset_time=$(date -r "$five_hour_reset" '+%H:%M' 2>/dev/null)
    [ -n "$reset_time" ] && five_hour_str="${five_hour_str}(→${reset_time})"
  fi
  out="$out $(printf '\033[34m%s\033[0m' "$five_hour_str")"
fi
if [ -n "$seven_day" ]; then
  seven_day_str=$(printf '7d:%.0f%%' "$seven_day")
  if [ -n "$seven_day_reset" ]; then
    reset_date=$(date -r "$seven_day_reset" '+%m/%d' 2>/dev/null)
    [ -n "$reset_date" ] && seven_day_str="${seven_day_str}(→${reset_date})"
  fi
  out="$out $(printf '\033[35m%s\033[0m' "$seven_day_str")"
fi
[ -n "$added" ] && out="$out $(printf '\033[32m+%s\033[0m' "$added")"
[ -n "$removed" ] && out="$out $(printf '\033[31m-%s\033[0m' "$removed")"

printf '%s' "$out"
