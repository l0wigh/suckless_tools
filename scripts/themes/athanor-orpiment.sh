#!/bin/bash

# Athanor — Orpiment (citrinitas, light)

# Global colors
sed -i '/#define c0/c\#define c0 #eddca8'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #9a3522'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #4f5a1c'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #7a4f06'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #34506a'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #763a48'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #2f6048'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #7d6c4c'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #6b6b6b'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #82291a'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #414a14'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #664105'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #2c4358'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #61303c'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #26503c'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #241a0c'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #7a4f06'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=light")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("athanor")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "athanor"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Athanor Orpiment",/; s/"dark":.*/"dark": "Athanor Orpiment",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/athanor-orpiment.png

gsettings set org.gnome.desktop.interface color-scheme prefer-light
