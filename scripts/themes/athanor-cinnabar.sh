#!/bin/bash

# Athanor — Cinnabar (rubedo)

# Global colors
sed -i '/#define c0/c\#define c0 #1c0e0c'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #f0643f'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #acaa6c'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #e2a24a'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #a0abbd'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #de808c'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #8cb8a0'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #d8c4ac'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #a8857a'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #ff7a56'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #c0bf82'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #f2be6e'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #b8c3d2'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #eb9ca5'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #a6d0b8'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #f6e8d4'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #e2a24a'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=dark")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("athanor")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "athanor"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Athanor Cinnabar",/; s/"dark":.*/"dark": "Athanor Cinnabar",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/athanor-cinnabar.png

gsettings set org.gnome.desktop.interface color-scheme prefer-dark
