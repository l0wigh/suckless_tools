#!/bin/bash

# Global colors (Plan9 / Acme)
# Normal: black, red, green, yellow, blue, magenta, cyan, white
# Bright: same hues, lighter
sed -i '/#define c0/c\#define c0 #ffffea'  /tmp/Xresources_switcher  # bg: Acme cream
sed -i '/#define c1/c\#define c1 #884444'  /tmp/Xresources_switcher  # red
sed -i '/#define c2/c\#define c2 #448844'  /tmp/Xresources_switcher  # green
sed -i '/#define c3/c\#define c3 #888844'  /tmp/Xresources_switcher  # yellow/olive
sed -i '/#define c4/c\#define c4 #444488'  /tmp/Xresources_switcher  # blue
sed -i '/#define c5/c\#define c5 #884488'  /tmp/Xresources_switcher  # magenta
sed -i '/#define c6/c\#define c6 #448888'  /tmp/Xresources_switcher  # cyan/teal
sed -i '/#define c7/c\#define c7 #cccccc'  /tmp/Xresources_switcher  # white/light gray
sed -i '/#define c8/c\#define c8 #888888'  /tmp/Xresources_switcher  # bright black/gray (Acme border: #99994c)
sed -i '/#define c9/c\#define c9 #cc8888'  /tmp/Xresources_switcher  # bright red
sed -i '/#define ca/c\#define ca #88cc88'  /tmp/Xresources_switcher  # bright green
sed -i '/#define cb/c\#define cb #cccc88'  /tmp/Xresources_switcher  # bright yellow
sed -i '/#define cc/c\#define cc #8888cc'  /tmp/Xresources_switcher  # bright blue (Acme tag border: #8888cc)
sed -i '/#define cd/c\#define cd #cc88cc'  /tmp/Xresources_switcher  # bright magenta
sed -i '/#define ce/c\#define ce #88cccc'  /tmp/Xresources_switcher  # bright cyan
sed -i '/#define cf/c\#define cf #333333'  /tmp/Xresources_switcher  # bright white
sed -i '/#define pr/c\#define pr #448888'  /tmp/Xresources_switcher  # prompt: teal (= c6)

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=light")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("athanor")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "acme"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Plan9 Acme",/; s/"dark":.*/"dark": "Plan9 Acme",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/plan9.jpg

gsettings set org.gnome.desktop.interface color-scheme prefer-light
