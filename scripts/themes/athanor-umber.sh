#!/bin/bash

# Athanor — Umber (nigredo)

# Global colors
sed -i '/#define c0/c\#define c0 #16120e'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #d25f42'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #8f9a5a'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #d49a3a'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #7f93a8'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #a8707a'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #7aa08c'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #cfc1a3'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #8d7d65'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #dd7357'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #b0b878'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #e8bd6a'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #a3b3c2'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #c9939a'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #9fc0ab'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #f3ead3'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #d49a3a'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=dark")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("athanor")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "athanor"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Athanor Umber",/; s/"dark":.*/"dark": "Athanor Umber",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/athanor-umber.png

gsettings set org.gnome.desktop.interface color-scheme prefer-dark
