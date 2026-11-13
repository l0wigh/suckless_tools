#!/bin/bash

# Global colors (Soft Sage Light)
# Light sage / pale green palette, low contrast, visual comfort
sed -i '/#define c0/c\#define c0 #e8eee5'  /tmp/Xresources_switcher
sed -i '/#define c1/c\#define c1 #b85443'  /tmp/Xresources_switcher
sed -i '/#define c2/c\#define c2 #4a7c59'  /tmp/Xresources_switcher
sed -i '/#define c3/c\#define c3 #8f6b28'  /tmp/Xresources_switcher
sed -i '/#define c4/c\#define c4 #3b7364'  /tmp/Xresources_switcher
sed -i '/#define c5/c\#define c5 #6c7769'  /tmp/Xresources_switcher
sed -i '/#define c6/c\#define c6 #3d7a6e'  /tmp/Xresources_switcher
sed -i '/#define c7/c\#define c7 #536359'  /tmp/Xresources_switcher
sed -i '/#define c8/c\#define c8 #95a396'  /tmp/Xresources_switcher
sed -i '/#define c9/c\#define c9 #cf6856'  /tmp/Xresources_switcher
sed -i '/#define ca/c\#define ca #3b6849'  /tmp/Xresources_switcher
sed -i '/#define cb/c\#define cb #aa8130'  /tmp/Xresources_switcher
sed -i '/#define cc/c\#define cc #2e6255'  /tmp/Xresources_switcher
sed -i '/#define cd/c\#define cd #586355'  /tmp/Xresources_switcher
sed -i '/#define ce/c\#define ce #2f695e'  /tmp/Xresources_switcher
sed -i '/#define cf/c\#define cf #1c2420'  /tmp/Xresources_switcher
sed -i '/#define pr/c\#define pr #4a7c59'  /tmp/Xresources_switcher

# Neovim
sed -i '/vim.cmd("set/c\vim.cmd("set background=light")' ~/.config/nvim/lua/theme.lua
sed -i '/vim.cmd.color/c\vim.cmd.colorscheme("soft-sage-light")' ~/.config/nvim/lua/theme.lua

# Helix
sed -i '/theme =/c\theme = "soft-sage-light"' ~/.config/helix/config.toml

# Zed Editor
sed 's/"light":.*/"light": "Soft Sage Light",/; s/"dark":.*/"dark": "Soft Sage Light",/' ~/.config/zed/settings.json > /tmp/zed_tmp.json && cat /tmp/zed_tmp.json > ~/.config/zed/settings.json && rm /tmp/zed_tmp.json

# Apply modifications
cp /tmp/Xresources_switcher ~/.Xresources

# Background
feh --bg-fill ~/wallpapers/soft-sage.jpg

gsettings set org.gnome.desktop.interface color-scheme prefer-light
