#!/bin/bash

# Update X resources database from file
xrdb -merge "$HOME/.Xresources" 2>/dev/null || true

mkdir -p "$HOME/.config/ghostty/themes"

# Convert xrdb palette to Ghostty theme format
xrdb -query | awk '
/^(\*\.)?color([0-9]|1[0-5]):/ {
    sub(/.*color/, "");
    split($0, a, ":[ \t]*");
    p[a[1]] = a[2];
}
END {
    for (i = 0; i <= 15; i++) {
        if (i in p) printf "palette = %d=%s\n", i, p[i];
    }
    if (0 in p) printf "background = %s\n", p[0];
    if (15 in p) printf "foreground = %s\n", p[15];
    if (7 in p) printf "selection-background = %s\n", p[7];
    if (0 in p) printf "selection-foreground = %s\n", p[0];
    if (15 in p) printf "cursor-color = %s\n", p[15];
}' > "$HOME/.config/ghostty/themes/xresources"

# Reload Ghostty if running
killall -SIGUSR2 ghostty 2>/dev/null || true
