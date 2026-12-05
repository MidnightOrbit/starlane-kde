#!/usr/bin/env bash
# Starlane — restore the desktop configuration saved before Starlane was applied.
set -euo pipefail
B="${1:-$(ls -d "$HOME"/starlane-backup-* | sort | head -1)}"
echo "Restoring from $B"
for f in kdeglobals plasmarc kwinrc kscreenlockerrc ksplashrc kcminputrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc; do
    [[ -f "$B/$f" ]] && cp "$B/$f" "$HOME/.config/$f"
done
[[ -f "$B/breezerc" ]] || rm -f "$HOME/.config/breezerc"
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile --delete
plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
systemctl --user restart plasma-plasmashell
echo "Restored. (Login/boot themes: run 'sudo ./system-install.sh --undo'.)"
