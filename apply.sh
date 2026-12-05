#!/usr/bin/env bash
# Starlane — switch the running Plasma session to the Starlane look.
# Normally run by starlane-install.sh.  --no-layout skips desktop/panel layout.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
QDBUS=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
kw() { kwriteconfig6 "$@"; }

# Colours, Plasma style, icons, splash, global theme id
PALETTE=${STARLANE_PALETTE:-Starlane}
plasma-apply-colorscheme "$PALETTE" >/dev/null || true
kw --file "${XDG_DATA_HOME:-$HOME/.local/share}/konsole/Starlane.profile" --group Appearance --key ColorScheme "$PALETTE"
plasma-apply-desktoptheme starlane >/dev/null || true
icons=breeze-dark
for t in Tela-circle-dark Papirus-Dark; do
    if [[ -d "$HOME/.local/share/icons/$t" || -d "/usr/share/icons/$t" ]]; then icons=$t; break; fi
done
/usr/lib/plasma-changeicons "$icons" >/dev/null 2>&1 || /usr/libexec/plasma-changeicons "$icons" >/dev/null 2>&1 \
    || kw --file kdeglobals --group Icons --key Theme "$icons"
lnf=com.starlane.desktop
[[ $PALETTE == Starlane ]] || lnf="com.starlane.$(tr '[:upper:]' '[:lower:]' <<<"${PALETTE#Starlane}").desktop"
kw --file kdeglobals --group KDE --key LookAndFeelPackage "$lnf"
kw --file kdeglobals --group KDE --key widgetStyle Breeze
kw --file ksplashrc --group KSplash --key Engine KSplashQML
kw --file ksplashrc --group KSplash --key Theme com.starlane.desktop

# Window decoration: Breeze, coloured by the Starlane scheme, soft deep shadows
kw --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
kw --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
kw --file breezerc --group Common --key ShadowSize ShadowLarge
kw --file breezerc --group Common --key ShadowStrength 190
kw --file breezerc --group Common --key ShadowColor "2,6,14"
kw --file breezerc --group Common --key OutlineIntensity OutlineLow
kw --file breezerc --group Windeco --key DrawTitleBarSeparator false

# Effects / animations
kw --file kwinrc --group Plugins --key starlanewarpEnabled true
kw --file kwinrc --group Plugins --key scaleEnabled false
kw --file kwinrc --group Plugins --key fadeEnabled false
kw --file kwinrc --group Plugins --key magiclampEnabled false
kw --file kwinrc --group Plugins --key starlanedockEnabled true
kw --file kwinrc --group Plugins --key fadingpopupsEnabled false
kw --file kwinrc --group Plugins --key starlaneholoEnabled true
# Starlane effects glow in the palette's accent colour
accent=$(kreadconfig6 --file "${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/$PALETTE.colors" --group Colors:Window --key DecorationFocus)
accent=$(awk -F, '{printf "#%02x%02x%02x", $1, $2, $3}' <<<"${accent:-164,124,255}")
for fx in starlanewarp starlanedock starlaneholo; do kw --file kwinrc --group "Effect-$fx" --key Accent "$accent"; done
kw --file kwinrc --group Plugins --key squashEnabled false
kw --file kwinrc --group Plugins --key blurEnabled true
kw --file kwinrc --group Plugins --key contrastEnabled true
kw --file kwinrc --group Plugins --key windowapertureEnabled true
kw --file kwinrc --group Plugins --key slideEnabled true
kw --file kwinrc --group Plugins --key wobblywindowsEnabled false
kw --file kwinrc --group Effect-blur --key BlurStrength 7
kw --file kwinrc --group Effect-blur --key NoiseStrength 3
kw --file kwinrc --group Effect-magiclamp --key AnimationDuration 280
kw --file kwinrc --group Effect-slide --key HorizontalGap 60
kw --file kwinrc --group Effect-slide --key SlideBackground false

# Lock screen: same animated space scene behind the Plasma lock UI
kw --file kscreenlockerrc --group Greeter --key WallpaperPlugin com.starlane.space
kw --file kscreenlockerrc --group Greeter --group Wallpaper --group com.starlane.space --group General --key PauseWhenCovered false
kw --file kscreenlockerrc --group Greeter --group Wallpaper --group com.starlane.space --group General --key HyperJumps true

# Konsole
kw --file konsolerc --group "Desktop Entry" --key DefaultProfile Starlane.profile

"$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

if [[ "${1:-}" != "--no-layout" ]]; then
    script=$(sed -e 's#@@GPU@@#gpu/gpu0#' -e 's#@@DISK@@##' -e 's#@@FANS@@##' -e 's#@@REBUILD@@#false#' "$SRC/layout.js")
    "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script"
fi
echo "Starlane applied."
