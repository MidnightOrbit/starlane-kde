#!/usr/bin/env bash
# Starlane — copy user-level theme components into ~/.local/share
# (normally run by starlane-install.sh)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
D="${XDG_DATA_HOME:-$HOME/.local/share}"

mkdir -p "$D/color-schemes" "$D/plasma/desktoptheme" "$D/plasma/wallpapers" "$D/plasma/plasmoids" \
         "$D/plasma/look-and-feel" "$D/kwin/effects" "$D/icons/hicolor/scalable/apps" "$D/konsole"

cp "$SRC"/colors/*.colors "$D/color-schemes/"
for pair in "plasma-theme/starlane:plasma/desktoptheme/starlane" \
            "wallpaper/com.starlane.space:plasma/wallpapers/com.starlane.space" \
            "plasmoids/com.starlane.telemetry:plasma/plasmoids/com.starlane.telemetry" \
            "plasmoids/com.starlane.chrono:plasma/plasmoids/com.starlane.chrono" \
            "plasmoids/com.starlane.control:plasma/plasmoids/com.starlane.control" \
            "kwin/effects/starlanewarp:kwin/effects/starlanewarp" \
            "kwin/effects/starlanedock:kwin/effects/starlanedock" \
            "kwin/effects/starlaneholo:kwin/effects/starlaneholo"; do
    from="$SRC/${pair%%:*}"; to="$D/${pair##*:}"
    rm -rf "$to"; cp -r "$from" "$to"
done
# Global themes (one per palette, shown in System Settings > Global Theme)
icons=breeze-dark
for t in Tela-circle-dark Papirus-Dark; do
    if [[ -d "$D/icons/$t" || -d "/usr/share/icons/$t" ]]; then icons=$t; break; fi
done
for pkg in "$SRC"/lookandfeel/com.starlane.*; do
    to="$D/plasma/look-and-feel/$(basename "$pkg")"
    rm -rf "$to"; cp -r "$pkg" "$to"
    sed -i "/^\[kdeglobals\]\[Icons\]/,/^\[/ s/^Theme=.*/Theme=$icons/" "$to/contents/defaults"
done

# Still wallpapers (1080p / 1440p / 4K, Plasma picks the right size per screen)
mkdir -p "$D/wallpapers"
for pkg in "$SRC"/stills/com.starlane.still.*; do
    to="$D/wallpapers/$(basename "$pkg")"
    rm -rf "$to"; cp -r "$pkg" "$to"
done

cp "$SRC/system-install.sh" "$D/plasma/plasmoids/com.starlane.control/contents/code/"
chmod +x "$D/plasma/plasmoids/com.starlane.control/contents/code/starlane-ctl"
cp "$SRC/art/starlane-icon.svg" "$D/icons/hicolor/scalable/apps/starlane.svg"
gtk-update-icon-cache -q "$D/icons/hicolor" 2>/dev/null || true

# Konsole: colour variants + profile (keep the user's chosen variant on reinstall)
cp "$SRC"/konsole/*.colorscheme "$D/konsole/"
[[ -f "$D/konsole/Starlane.profile" ]] || cp "$SRC/konsole/Starlane.profile" "$D/konsole/"

# Handy terminal command: starlane-ctl
mkdir -p "$HOME/.local/bin"
ln -sf "$D/plasma/plasmoids/com.starlane.control/contents/code/starlane-ctl" "$HOME/.local/bin/starlane-ctl"
echo "Starlane user components installed."
