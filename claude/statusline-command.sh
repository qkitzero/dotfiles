#!/bin/sh
input=$(cat)

eval "$(printf '%s' "$input" | jq -r '
  "cwd=\((.workspace.current_dir // .cwd // "") | @sh)",
  "model=\((.model.display_name // "") | @sh)",
  "effort=\((.effort.level // "") | @sh)",
  "used=\((.context_window.used_percentage // "") | @sh)",
  "added=\((.cost.total_lines_added // "") | @sh)",
  "removed=\((.cost.total_lines_removed // "") | @sh)",
  "five_hour=\((.rate_limits.five_hour.used_percentage // "") | @sh)",
  "five_hour_reset=\((.rate_limits.five_hour.resets_at // "") | @sh)",
  "seven_day=\((.rate_limits.seven_day.used_percentage // "") | @sh)",
  "seven_day_reset=\((.rate_limits.seven_day.resets_at // "") | @sh)",
  "pr_number=\((.pr.number // "") | @sh)",
  "pr_url=\((.pr.url // "") | @sh)",
  "pr_state=\((.pr.review_state // "") | @sh)",
  "pr_kind=\((.pr.kind // "") | @sh)",
  "cache_cold=\((if .prompt_cache.caching_observed == true and .prompt_cache.warm == false then "1" else "" end) | @sh)"
')"

GRAY='\033[90m'
RESET='\033[0m'

pct_color() {
  p=$(printf '%.0f' "$1" 2>/dev/null)
  if [ "${p:-0}" -ge 90 ]; then
    printf '\033[1;31m'
  elif [ "${p:-0}" -ge 70 ]; then
    printf '\033[33m'
  else
    printf '\033[32m'
  fi
}

fmt_epoch() {
  date -r "$1" "$2" 2>/dev/null || date -d "@$1" "$2" 2>/dev/null
}

usage_segment() {
  label=$1 pct=$2 reset=$3 reset_fmt=$4
  seg=$(printf "${GRAY}%s:${RESET}%s%.0f%%${RESET}" "$label" "$(pct_color "$pct")" "$pct")
  if [ -n "$reset" ]; then
    reset_str=$(fmt_epoch "$reset" "$reset_fmt")
    [ -n "$reset_str" ] && seg="${seg}$(printf "${GRAY}(%s)${RESET}" "$reset_str")"
  fi
  printf '%s' "$seg"
}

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

if [ -n "$pr_number" ]; then
  prefix='#'
  [ "$pr_kind" = "mr" ] && prefix='!'
  case "$pr_state" in
    approved) mark=$(printf '\033[32m✓\033[0m') ;;
    changes_requested) mark=$(printf '\033[31m✗\033[0m') ;;
    pending) mark=$(printf '\033[33m●\033[0m') ;;
    draft) mark=$(printf "${GRAY}○${RESET}") ;;
    *) mark='' ;;
  esac
  pr_text=$(printf '\033[34m%s%s\033[0m' "$prefix" "$pr_number")
  [ -n "$pr_url" ] && pr_text=$(printf '\033]8;;%s\033\\%s\033]8;;\033\\' "$pr_url" "$pr_text")
  out="$out ${pr_text}${mark}"
fi

[ -n "$used" ] && out="$out $(usage_segment ctx "$used" '' '')"
[ -n "$five_hour" ] && out="$out $(usage_segment 5h "$five_hour" "$five_hour_reset" '+%H:%M')"
[ -n "$seven_day" ] && out="$out $(usage_segment 7d "$seven_day" "$seven_day_reset" '+%m/%d')"
[ -n "$cache_cold" ] && out="$out $(printf '\033[33mcache:cold\033[0m')"
[ -n "$added" ] && out="$out $(printf '\033[32m+%s\033[0m' "$added")"
[ -n "$removed" ] && out="$out $(printf '\033[31m-%s\033[0m' "$removed")"

if [ -n "$model" ]; then
  model_str=$model
  [ -n "$effort" ] && model_str="${model_str}·${effort}"
  out="$out $(printf "${GRAY}%s${RESET}" "$model_str")"
fi

printf '%s' "$out"
