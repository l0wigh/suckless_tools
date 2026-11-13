#!/bin/bash

# Global colors (Soft Sage)
# Monochrome green / sage palette, low contrast, visual comfort
sed -i '/#define c0/c\#define c0 #1b201e'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #d9907f'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #8fbf9f'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #d4b87a'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #7fb3a0'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #a9b3a5'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #9cc9b8'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #c4cbbf'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #5a6459'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #e8a898'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #b4d8c0'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #e6cc96'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #a6c9b8'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #bcc6b4'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #b8dccb'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #e4ebe0'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #8fbf9f'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=dark")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("soft-sage")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "soft-sage"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Soft Sage",/; s/"dark":.*/"dark": "Soft Sage",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/soft-sage.jpg

gsettings set org.gnome.desktop.interface color-scheme prefer-dark
