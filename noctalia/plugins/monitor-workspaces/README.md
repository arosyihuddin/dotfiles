# Monitor Workspaces

A local Noctalia bar widget for this Hyprland dotfiles setup.

It displays workspace numbers relative to the monitor hosting each bar:
- `eDP-1`: global IDs starting at 1
- `HDMI-A-1`: global IDs starting at 1,000,001

The widget reads Hyprland workspace and monitor snapshots, filters to the current bar output, sorts by global ID, and renders local labels. Clicking a label focuses that workspace. One trailing slot is always shown to create the next workspace, even when the last existing workspace is empty.

The plugin uses Noctalia's Luau plugin API and `hyprctl`; no external daemon or persistent service is installed.
