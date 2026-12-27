#!/usr/bin/env bash
# Simple niri setup for Arch Linux. Run as your normal user: bash niri-setup.sh /path/to/wallpaper.jpg
# Uses train-carriage.jpg from the same folder unless you give another image.
set -euo pipefail

wall="${1:-$(dirname "$0")/train-carriage.jpg}"
[ -f "$wall" ] || { echo "Wallpaper not found: $wall (put train-carriage.jpg next to this script)"; exit 1; }

sudo pacman -Syu --needed niri xwayland-satellite waybar fuzzel alacritty mako \
  swaylock swaybg xdg-desktop-portal-gnome xdg-desktop-portal-gtk \
  wireplumber pipewire-pulse brightnessctl playerctl noto-fonts matugen

# Back up any existing configs before writing new ones
stamp=$(date +%Y%m%d-%H%M%S)
for n in niri/config.kdl niri/colors.kdl waybar/config.jsonc waybar/style.css waybar/colors.css \
         matugen/config.toml alacritty/alacritty.toml fuzzel/fuzzel.ini mako/config; do
  f="$HOME/.config/$n"
  if [ -f "$f" ]; then cp "$f" "$f.backup-$stamp"; fi
done
mkdir -p "$HOME"/.config/{niri,waybar,alacritty,fuzzel,mako,matugen/templates} "$HOME/.local/bin"

cat > "$HOME/.config/niri/config.kdl" <<'EOF'
input {
    keyboard {
        xkb { layout "us"; }
    }
    touchpad {
        tap
        natural-scroll
    }
    focus-follows-mouse max-scroll-amount="0%"
}

layout {
    gaps 12
    default-column-width { proportion 0.5; }
    preset-column-widths {
        proportion 0.33333
        proportion 0.5
        proportion 0.66667
    }
    focus-ring {
        width 2
    }
}

window-rule {
    geometry-corner-radius 10
    clip-to-geometry true
    draw-border-with-background false
}

// Frosted glass
blur {
    passes 3
    offset 3
    noise 0.02
    saturation 1.5
}
window-rule {
    match app-id="^Alacritty$"
    background-effect { blur true; }
}
layer-rule {
    match namespace="^waybar$"
    match namespace="^launcher$"
    match namespace="^notifications$"
    geometry-corner-radius 14
    background-effect { blur true; }
}

// Wallpaper colours, written by matugen
include "colors.kdl"

prefer-no-csd
spawn-at-startup "waybar"
spawn-at-startup "mako"
spawn-sh-at-startup "swaybg -m fill -i $HOME/.config/wallpaper"

binds {
    Mod+Shift+Slash { show-hotkey-overlay; }
    Mod+T { spawn "alacritty"; }
    Mod+D { spawn "fuzzel"; }
    Mod+Alt+L { spawn "swaylock" "-c" "1e1e2e"; }
    Mod+Q { close-window; }
    Mod+O { toggle-overview; }

    Mod+Left  { focus-column-left; }
    Mod+Right { focus-column-right; }
    Mod+Up    { focus-window-or-workspace-up; }
    Mod+Down  { focus-window-or-workspace-down; }
    Mod+Ctrl+Left  { move-column-left; }
    Mod+Ctrl+Right { move-column-right; }
    Mod+Ctrl+Up    { move-window-up-or-to-workspace-up; }
    Mod+Ctrl+Down  { move-window-down-or-to-workspace-down; }

    Mod+1 { focus-workspace 1; }
    Mod+2 { focus-workspace 2; }
    Mod+3 { focus-workspace 3; }
    Mod+Ctrl+1 { move-column-to-workspace 1; }
    Mod+Ctrl+2 { move-column-to-workspace 2; }
    Mod+Ctrl+3 { move-column-to-workspace 3; }

    Mod+R { switch-preset-column-width; }
    Mod+F { maximize-column; }
    Mod+Shift+F { fullscreen-window; }
    Mod+V { toggle-window-floating; }
    Print { screenshot; }
    Mod+Shift+E { quit; }

    XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "-l" "1.0" "@DEFAULT_AUDIO_SINK@" "5%+"; }
    XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
    XF86AudioMute allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
    XF86AudioPlay { spawn "playerctl" "play-pause"; }
    XF86MonBrightnessUp { spawn "brightnessctl" "set" "5%+"; }
    XF86MonBrightnessDown { spawn "brightnessctl" "set" "5%-"; }
}
EOF

cat > "$HOME/.config/waybar/config.jsonc" <<'EOF'
{
  "layer": "top",
  "position": "top",
  "height": 34,
  "margin-top": 8,
  "margin-left": 12,
  "margin-right": 12,
  "spacing": 6,
  "modules-left": ["custom/launcher", "niri/workspaces", "niri/window"],
  "modules-center": ["clock"],
  "modules-right": ["tray", "cpu", "memory", "network", "pulseaudio", "backlight", "battery"],

  "custom/launcher": { "format": "Apps", "tooltip": false, "on-click": "fuzzel" },
  "niri/workspaces": { "format": "{index}" },
  "niri/window": { "max-length": 40 },
  "clock": { "format": "{:%a %d %b  %H:%M}", "tooltip-format": "<tt>{calendar}</tt>" },
  "cpu": { "format": "CPU {usage}%", "interval": 5 },
  "memory": { "format": "RAM {percentage}%", "interval": 5 },
  "network": { "format-wifi": "WiFi {signalStrength}%", "format-ethernet": "Wired", "format-disconnected": "Offline", "tooltip-format": "{ifname}: {ipaddr}" },
  "pulseaudio": { "format": "Vol {volume}%", "format-muted": "Muted", "on-click": "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
  "backlight": { "format": "Light {percent}%" },
  "battery": { "format": "Bat {capacity}%", "format-charging": "Charging {capacity}%", "states": { "warning": 30, "critical": 15 } }
}
EOF

cat > "$HOME/.config/waybar/style.css" <<'EOF'
@import "colors.css";

* {
  font-family: "Noto Sans", sans-serif;
  font-size: 13px;
  border: none;
  min-height: 0;
}
window#waybar {
  background: alpha(@surface, 0.6);
  color: @on_surface;
  border: 1px solid alpha(@on_surface, 0.18);
  border-radius: 14px;
}
#custom-launcher, #workspaces, #window, #clock, #tray, #cpu, #memory,
#network, #pulseaudio, #backlight, #battery { padding: 2px 10px; margin: 4px 0; border-radius: 9px; }
#custom-launcher { background: @primary; color: @on_primary; font-weight: bold; margin-left: 4px; }
#workspaces { padding: 0; }
#workspaces button { color: @on_surface; padding: 0 8px; border-radius: 9px; }
#workspaces button.active { background: alpha(@primary, 0.8); color: @on_primary; }
#clock { font-weight: bold; }
#battery.warning { color: @tertiary; }
#battery.critical:not(.charging) { background: @error; color: @on_error; }
EOF

# Matugen templates
t="$HOME/.config/matugen/templates"

cat > "$HOME/.config/matugen/config.toml" <<'EOF'
[config]

[templates.waybar]
input_path = '~/.config/matugen/templates/waybar.css'
output_path = '~/.config/waybar/colors.css'

[templates.niri]
input_path = '~/.config/matugen/templates/niri.kdl'
output_path = '~/.config/niri/colors.kdl'

[templates.alacritty]
input_path = '~/.config/matugen/templates/alacritty.toml'
output_path = '~/.config/alacritty/alacritty.toml'

[templates.fuzzel]
input_path = '~/.config/matugen/templates/fuzzel.ini'
output_path = '~/.config/fuzzel/fuzzel.ini'

[templates.mako]
input_path = '~/.config/matugen/templates/mako'
output_path = '~/.config/mako/config'
EOF

cat > "$t/waybar.css" <<'EOF'
@define-color surface {{colors.surface.default.hex}};
@define-color on_surface {{colors.on_surface.default.hex}};
@define-color primary {{colors.primary.default.hex}};
@define-color on_primary {{colors.on_primary.default.hex}};
@define-color tertiary {{colors.tertiary.default.hex}};
@define-color error {{colors.error.default.hex}};
@define-color on_error {{colors.on_error.default.hex}};
EOF

cat > "$t/niri.kdl" <<'EOF'
layout {
    focus-ring {
        active-color "{{colors.primary.default.hex}}"
        inactive-color "{{colors.outline_variant.default.hex}}"
    }
}
EOF

cat > "$t/alacritty.toml" <<'EOF'
[window]
opacity = 0.65
padding = { x = 12, y = 12 }

[colors.primary]
background = "{{colors.surface.default.hex}}"
foreground = "{{colors.on_surface.default.hex}}"
EOF

cat > "$t/fuzzel.ini" <<'EOF'
[main]
font=Noto Sans:size=12

[colors]
background={{colors.surface.default.hex_stripped}}88
text={{colors.on_surface.default.hex_stripped}}ff
input={{colors.on_surface.default.hex_stripped}}ff
prompt={{colors.primary.default.hex_stripped}}ff
match={{colors.primary.default.hex_stripped}}ff
selection={{colors.primary.default.hex_stripped}}55
selection-text={{colors.on_surface.default.hex_stripped}}ff
selection-match={{colors.primary.default.hex_stripped}}ff
border={{colors.on_surface.default.hex_stripped}}2e

[border]
width=1
radius=14
EOF

cat > "$t/mako" <<'EOF'
background-color={{colors.surface.default.hex}}88
text-color={{colors.on_surface.default.hex}}
border-color={{colors.primary.default.hex}}88
border-size=1
border-radius=14
padding=12
default-timeout=5000
EOF

# Command to change wallpaper and colours later
cat > "$HOME/.local/bin/set-wallpaper" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[ -f "${1:-}" ] || { echo "Usage: set-wallpaper image.jpg"; exit 1; }
dest="$HOME/.config/wallpaper"
[ "$(realpath "$1")" = "$(realpath -m "$dest")" ] || cp "$1" "$dest"
matugen image "$dest" -m dark --source-color-index 0
if [ -n "${NIRI_SOCKET:-}" ]; then
  pkill -x swaybg || true
  niri msg action spawn -- swaybg -m fill -i "$dest"
  pkill -SIGUSR2 -x waybar || true
  makoctl reload || true
fi
EOF
chmod +x "$HOME/.local/bin/set-wallpaper"
"$HOME/.local/bin/set-wallpaper" "$wall"

niri validate
echo "Done. Log out, then pick Niri on your login screen (or type niri-session in a text console)."
