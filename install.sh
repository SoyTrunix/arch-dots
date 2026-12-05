#!/bin/bash
# Restaura mis dotfiles en una instalación nueva de Arch + Hyprland.
# Uso: ./install.sh            (instala paquetes y copia configs)
#      ./install.sh --no-pkgs  (solo configs)
set -euo pipefail

DOTS="$(cd "$(dirname "$0")" && pwd)"
BACKUP="$HOME/dots-backup-$(date +%F-%H%M)"

# Copia src -> dst. Si dst ya existe, decide qué hacer con lo que había.
place() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" || -L "$dst" ]]; then
        # TODO(human): decidir qué hacer con el archivo/carpeta que ya existe en $dst
        :
    fi
    cp -a "$src" "$dst"
}

# 1. Paquetes
if [[ "${1:-}" != "--no-pkgs" ]]; then
    sudo pacman -S --needed - < "$DOTS/packages/pacman.txt"
    if ! command -v yay >/dev/null; then
        sudo pacman -S --needed git base-devel
        git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin
        (cd /tmp/yay-bin && makepkg -si --noconfirm)
    fi
    yay -S --needed - < "$DOTS/packages/aur.txt"
fi

# 2. Configs de ~/.config
for item in "$DOTS"/config/*; do
    place "$item" "$HOME/.config/$(basename "$item")"
done

# 3. Archivos del home (.Xresources, .bashrc...)
for item in "$DOTS"/home/.[!.]*; do
    place "$item" "$HOME/$(basename "$item")"
done

# 4. Fuentes, cursores e íconos
place "$DOTS/local/share/fonts" "$HOME/.local/share/fonts"
for theme in "$DOTS"/icons/*; do
    place "$theme" "$HOME/.local/share/icons/$(basename "$theme")"
done
mkdir -p "$HOME/.icons"
ln -sfn "$HOME/.local/share/icons/Bibata-Modern-Ice" "$HOME/.icons/Bibata-Modern-Ice"
place "$DOTS/icons/default" "$HOME/.icons/default"
fc-cache -f

# 5. Wallpapers
mkdir -p "$HOME/Pictures/Wallpapers"
cp -a "$DOTS"/wallpapers/Wallpaper.png "$HOME/Pictures/"
cp -a "$DOTS"/wallpapers/* "$HOME/Pictures/Wallpapers/"

# 6. Ajustes que no viven en archivos
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
gsettings set org.gnome.desktop.interface icon-theme 'Modern-Office-Day-Icons'
gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'
gsettings set org.gnome.desktop.interface font-name 'JetBrainsMono Nerd Font 11'
gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font Mono 11'
echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
command -v fish >/dev/null && [[ "$SHELL" != *fish ]] && chsh -s "$(command -v fish)"

echo "Listo. Cierra sesión y vuelve a entrar en Hyprland."
