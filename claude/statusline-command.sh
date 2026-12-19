#!/bin/sh
input=$(cat)

eval "$(printf '%s' "$input" | jq -r '
  "cwd=\((.workspace.current_dir // .cwd // "") | @sh)",
  "model=\((.model.display_name // "") | @sh)",
  "used=\((.context_window.used_percentage // "") | @sh)",
  "added=\((.cost.total_lines_added // "") | @sh)",
  "removed=\((.cost.total_lines_removed // "") | @sh)",
  "five_hour=\((.rate_limits.five_hour.used_percentage // "") | @sh)",
  "five_hour_reset=\((.rate_limits.five_hour.resets_at // "") | @sh)",
  "seven_day=\((.rate_limits.seven_day.used_percentage // "") | @sh)",
  "seven_day_reset=\((.rate_limits.seven_day.resets_at // "") | @sh)"
')"

dir=''
branch=''
if [ -n "$cwd" ]; then
  dir=$(basename "$cwd")
  branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null ||
    git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
fi

# Build output
out=$(printf '\033[36m%s\033[0m' "$dir")
[ -n "$branch" ] && out="$out $(printf '\033[31m%s\033[0m' "$branch")"
[ -n "$used" ] && out="$out $(printf '\033[30mctx:\033[0m\033[33m%.0f%%\033[0m' "$used")"
if [ -n "$five_hour" ]; then
  five_hour_str=$(printf '\033[30m5h:\033[0m\033[34m%.0f%%\033[0m' "$five_hour")
  if [ -n "$five_hour_reset" ]; then
    reset_time=$(date -r "$five_hour_reset" '+%H:%M' 2>/dev/null)
    [ -n "$reset_time" ] && five_hour_str="${five_hour_str}$(printf '\033[30m(%s)\033[0m' "$reset_time")"
  fi
  out="$out $five_hour_str"
fi
if [ -n "$seven_day" ]; then
  seven_day_str=$(printf '\033[30m7d:\033[0m\033[35m%.0f%%\033[0m' "$seven_day")
  if [ -n "$seven_day_reset" ]; then
    reset_date=$(date -r "$seven_day_reset" '+%m/%d' 2>/dev/null)
    [ -n "$reset_date" ] && seven_day_str="${seven_day_str}$(printf '\033[30m(%s)\033[0m' "$reset_date")"
  fi
  out="$out $seven_day_str"
fi
[ -n "$added" ] && out="$out $(printf '\033[32m+%s\033[0m' "$added")"
[ -n "$removed" ] && out="$out $(printf '\033[31m-%s\033[0m' "$removed")"
[ -n "$model" ] && out="$out $(printf '\033[30m%s\033[0m' "$model")"

printf '%s' "$out"
