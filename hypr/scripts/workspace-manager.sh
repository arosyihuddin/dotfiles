#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-next}"

get_active() {
  hyprctl -j activeworkspace
}

get_monitor() {
  jq -r '.monitor' <<<"$1"
}

# Close numeric gaps on the focused monitor by changing workspace IDs.
# If the destination ID belongs to another monitor, stop rather than touching it.
compact_monitor() {
  local active monitor workspaces ids id expected changed conflict
  active="$(get_active)"
  monitor="$(get_monitor "$active")"

  while true; do
    workspaces="$(hyprctl -j workspaces)"
    ids="$(jq -r --arg monitor "$monitor" '[.[] | select(.monitor == $monitor and .id > 0) | .id] | sort | .[]' <<<"$workspaces")"
    expected=1
    changed=0

    while IFS= read -r id; do
      [[ -n "$id" ]] || continue
      if (( id > expected )); then
        conflict="$(jq -r --arg monitor "$monitor" --argjson target "$expected" 'any(.[]; .id == $target and .monitor != $monitor)' <<<"$workspaces")"
        if [[ "$conflict" == "true" ]]; then
          return 0
        fi
        hyprctl dispatch "hl.dsp.workspace.change_id({ workspace = '$id', id = $expected })" >/dev/null
        sleep 0.05
        changed=1
        break
      fi
      expected=$((id + 1))
    done <<<"$ids"

    (( changed == 1 )) || break
  done
}

focus_adjacent() {
  local direction active monitor active_id windows workspaces target conflict
  direction="$1"
  compact_monitor
  active="$(get_active)"
  monitor="$(get_monitor "$active")"
  active_id="$(jq -r '.id' <<<"$active")"
  windows="$(jq -r '.windows // 0' <<<"$active")"
  workspaces="$(hyprctl -j workspaces)"

  if [[ "$direction" == "next" ]]; then
    target="$(jq -r --arg monitor "$monitor" --argjson current "$active_id" '[.[] | select(.monitor == $monitor and .id > $current) | .id] | sort | .[0] // empty' <<<"$workspaces")"
    if [[ -z "$target" ]]; then
      [[ "$windows" != "0" ]] || return 0
      target=$((active_id + 1))
      conflict="$(jq -r --arg monitor "$monitor" --argjson target "$target" 'any(.[]; .id == $target and .monitor != $monitor)' <<<"$workspaces")"
      [[ "$conflict" != "true" ]] || return 0
    fi
  else
    target="$(jq -r --arg monitor "$monitor" --argjson current "$active_id" '[.[] | select(.monitor == $monitor and .id < $current) | .id] | sort | last // empty' <<<"$workspaces")"
    [[ -n "$target" ]] || return 0
  fi

  hyprctl dispatch "hl.dsp.focus({ workspace = '$target' })" >/dev/null
}

move_window() {
  local direction
  direction="$1"
  hyprctl dispatch "hl.dsp.window.move({ workspace = 'r${direction}', follow = true })" >/dev/null
  sleep 0.1
  compact_monitor
}

case "$MODE" in
  next)      focus_adjacent next ;;
  prev)      focus_adjacent prev ;;
  move-next) move_window +1 ;;
  move-prev) move_window -1 ;;
  compact)   compact_monitor ;;
  *) echo "Usage: $0 {next|prev|move-next|move-prev|compact}" >&2; exit 2 ;;
esac
