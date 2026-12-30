#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-next}"
ARG="${2:-}"
RANGE=1000000

active_json() { hyprctl -j activeworkspace; }
workspaces_json() { hyprctl -j workspaces; }

monitor_base() {
  local monitor monitor_id
  monitor="$(active_json | jq -r '.monitor')"
  monitor_id="$(hyprctl -j monitors | jq -r --arg monitor "$monitor" '.[] | select(.name == $monitor) | .id')"
  [[ "$monitor_id" =~ ^[0-9]+$ ]] || {
    echo "Cannot resolve monitor ID for: $monitor" >&2
    return 1
  }

  # Workspace IDs are global in Hyprland. Each monitor gets a million-ID block.
  case "$monitor" in
    eDP-1)    echo 1 ;;
    HDMI-A-1) echo 1000001 ;;
    *)        echo "$((monitor_id * RANGE + 1))" ;;
  esac
}

compact_monitor() {
  local base monitor workspaces ids id expected changed
  base="$(monitor_base)"
  monitor="$(active_json | jq -r '.monitor')"
  while true; do
    workspaces="$(workspaces_json)"
    ids="$(jq -r --arg monitor "$monitor" --argjson base "$base" --argjson range "$RANGE" '[.[] | select(.monitor == $monitor and .type == "normal" and .id >= $base and .id < ($base + $range)) | .id] | sort | .[]' <<<"$workspaces")"
    expected="$base"
    changed=0

    while IFS= read -r id; do
      [[ -n "$id" ]] || continue
      if (( id > expected )); then
        hyprctl dispatch "hl.dsp.workspace.change_id({ workspace = \"$id\", id = $expected })" >/dev/null
        sleep 0.05
        changed=1
        break
      fi
      expected=$((id + 1))
    done <<<"$ids"

    (( changed == 1 )) || break
  done
}

focus_local() {
  local index="$1" base target
  [[ "$index" =~ ^[1-9][0-9]*$ ]] || { echo "Workspace index must be a positive integer" >&2; exit 2; }
  compact_monitor
  base="$(monitor_base)"
  target=$((base + index - 1))
  (( target < base + RANGE )) || { echo "Workspace index exceeds this monitor's allocated range" >&2; exit 2; }
  hyprctl dispatch "hl.dsp.focus({ workspace = \"$target\" })" >/dev/null
}

focus_adjacent() {
  local direction="$1" base active active_id windows workspaces target monitor
  compact_monitor
  base="$(monitor_base)"
  active="$(active_json)"
  active_id="$(jq -r '.id' <<<"$active")"
  windows="$(jq -r '.windows // 0' <<<"$active")"
  monitor="$(jq -r '.monitor' <<<"$active")"
  workspaces="$(workspaces_json)"

  if [[ "$direction" == "next" ]]; then
    target="$(jq -r --arg monitor "$monitor" --argjson current "$active_id" --argjson base "$base" --argjson range "$RANGE" '[.[] | select(.monitor == $monitor and .type == "normal" and .id >= $base and .id < ($base + $range) and .id > $current) | .id] | sort | .[0] // empty' <<<"$workspaces")"
    if [[ -z "$target" ]]; then
      [[ "$windows" != "0" ]] || return 0
      target=$((active_id + 1))
      (( target < base + RANGE )) || return 0
    fi
  else
    target="$(jq -r --arg monitor "$monitor" --argjson current "$active_id" --argjson base "$base" --argjson range "$RANGE" '[.[] | select(.monitor == $monitor and .type == "normal" and .id >= $base and .id < ($base + $range) and .id < $current) | .id] | sort | last // empty' <<<"$workspaces")"
    [[ -n "$target" ]] || return 0
  fi

  hyprctl dispatch "hl.dsp.focus({ workspace = \"$target\" })" >/dev/null
}

move_local() {
  local index="$1" base target
  [[ "$index" =~ ^[1-9][0-9]*$ ]] || { echo "Workspace index must be a positive integer" >&2; exit 2; }
  compact_monitor
  base="$(monitor_base)"
  target=$((base + index - 1))
  (( target < base + RANGE )) || { echo "Workspace index exceeds this monitor's allocated range" >&2; exit 2; }
  hyprctl dispatch "hl.dsp.window.move({ workspace = '$target' })" >/dev/null
}

move_adjacent() {
  local direction="$1" base active_id target
  base="$(monitor_base)"
  active_id="$(active_json | jq -r '.id')"
  if [[ "$direction" == "next" ]]; then
    target=$((active_id + 1))
  else
    target=$((active_id - 1))
  fi
  (( target >= base && target < base + RANGE )) || return 0
  hyprctl dispatch "hl.dsp.window.move({ workspace = '$target' })" >/dev/null
  sleep 0.1
  compact_monitor
}

case "$MODE" in
  focus)      focus_local "$ARG" ;;
  move)       move_local "$ARG" ;;
  next)       focus_adjacent next ;;
  prev)       focus_adjacent prev ;;
  move-next)  move_adjacent next ;;
  move-prev)  move_adjacent prev ;;
  compact)    compact_monitor ;;
  *) echo "Usage: $0 {focus|move} INDEX | {next|prev|move-next|move-prev|compact}" >&2; exit 2 ;;
esac
