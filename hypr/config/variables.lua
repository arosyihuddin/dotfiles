-- Hyprland default apps

TERMINAL     = "kitty"
FILE_MANAGER = os.getenv("HOME") .. "/.local/bin/hyprfm"
BROWSER      = "brave-origin"
EDITOR       = "gnome-text-editor --new-window"
CALCULATOR   = "gnome-calculator"

-- Monitors
MONITOR1 = "eDP-1"
MONITOR2 = "HDMI-A-1"
MONITOR3 = ""
PRIMARY_MONITOR = MONITOR1

-- Workspaces use monitor-specific ID ranges managed by workspace-manager.sh.
