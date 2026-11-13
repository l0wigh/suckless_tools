#!/bin/bash

# Athanor — Vellum (albedo, light)

# Global colors
sed -i '/#define c0/c\#define c0 #ece1c6'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #9a3522'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #5a6328'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #7c5510'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #3f5570'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #7a3f4c'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #3e6650'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #8d7d65'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #6b6b6b'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #7f2a1a'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #4a5220'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #6a480c'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #33465c'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #64323e'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #315341'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #2b241c'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #7c5510'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=light")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("athanor")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "athanor"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Athanor Vellum",/; s/"dark":.*/"dark": "Athanor Vellum",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/athanor-vellum.png

gsettings set org.gnome.desktop.interface color-scheme prefer-light
