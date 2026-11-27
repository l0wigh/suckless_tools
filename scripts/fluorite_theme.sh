#!/bin/bash

scrot -o /tmp/theme_snapshot.png
cp ~/.Xresources /tmp/Xresources_switcher
COUNT=4

# a theme name as argument skips the dmenu (used by the strata shell theme picker)
if [ -n "$1" ]; then
    SELECTED="$1"
else
SELECTED=$(printf "gruvbox
soft-sage
soft-sage-light
athanor-umber
athanor-vellum
athanor-orpiment
athanor-cinnabar
iceberg
sakura
sakura-light
rosepine
oxocarbon
catppuccin
vscode
cole
cursor
tokyonight-storm
edge-light
plan9
solarized-light
solarized-dark
melange-light" | dmenu -c -l $COUNT -p "Theme: ") || exit 0
fi

# Screen capture for Quickshell transition (must be BEFORE theme changes)
# sleep 0.35
echo "show" > /tmp/theme_transition_signal

$HOME/tools/suckless_tools/scripts/themes/$SELECTED.sh

# Sync xsettingsd so Firefox/GTK apps switch live (XSETTINGS broadcast)
XSETTINGS_CONF="$HOME/.config/xsettingsd/xsettingsd.conf"
if [ -f "$XSETTINGS_CONF" ]; then
    COLOR_SCHEME=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null | tr -d "'")
    [ -n "$COLOR_SCHEME" ] && sed -i "s|^Gtk/ColorScheme.*|Gtk/ColorScheme \"$COLOR_SCHEME\"|" "$XSETTINGS_CONF"
    if pidof xsettingsd >/dev/null 2>&1; then
        pkill -HUP xsettingsd
    else
        xsettingsd &
    fi
fi

# cp ~/.config/polybar/$SELECTED.ini ~/.config/polybar/theme.ini

# Reload dunst (NEEDS a fix)
# ~/tools/suckless_tools/scripts/dunst_xrdb.sh

# Reload Ghostty from xrdb
$HOME/tools/suckless_tools/scripts/ghostty_xrdb.sh

# Reload St and nvim
pidof nvim | xargs kill -s USR1 2>/dev/null
sleep 0.025
pidof st | xargs kill -s USR1 2>/dev/null
# $HOME/tools/suckless_tools/scripts/multi_polybar.sh

# Wait for terminals to redraw
# sleep 0.2
echo "hide" > /tmp/theme_transition_signal

# notify-send -u low "Theme loaded"
