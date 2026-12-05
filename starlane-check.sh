#!/usr/bin/env bash
# Starlane — check that the theme is installed and working.
#   ./starlane-check.sh
# Read-only: it changes nothing and needs no sudo. Each problem comes with a fix.
set -uo pipefail
SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
QDBUS=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)
FAIL=0; WARN=0

if [[ -t 1 ]]; then G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; B=$'\e[1m'; D=$'\e[2m'; N=$'\e[0m'
else G= R= Y= B= D= N=; fi
ok()   { printf '  %s✔%s %s\n' "$G" "$N" "$1"; }
bad()  { printf '  %s✖%s %s\n    %s→ %s%s\n' "$R" "$N" "$1" "$D" "$2" "$N"; FAIL=$((FAIL + 1)); }
warn() { printf '  %s!%s %s\n    %s→ %s%s\n' "$Y" "$N" "$1" "$D" "$2" "$N"; WARN=$((WARN + 1)); }
section() { printf '\n%s%s%s\n' "$B" "$1" "$N"; }
rc() { kreadconfig6 "$@" 2>/dev/null; }

echo "${B}Starlane check${N}"

# ------------------------------------------------------------------ system
section "Your system"
if command -v plasmashell >/dev/null; then
    pv=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1)
    if [[ ${pv%%.*} -ge 6 ]]; then ok "KDE Plasma $pv"; else bad "KDE Plasma $pv is too old" "Starlane needs Plasma 6 or newer."; fi
else
    bad "KDE Plasma not found" "Starlane is a theme for KDE Plasma 6."
fi
for t in kwriteconfig6 kreadconfig6 plasma-apply-colorscheme plasma-apply-desktoptheme; do
    command -v "$t" >/dev/null || bad "Missing tool: $t" "It comes with Plasma 6 — reinstall your Plasma packages."
done
[[ -n $QDBUS ]] && ok "qdbus found" || bad "qdbus not found" "Install qt6-tools (Arch: qt6-tools, Fedora: qt6-qttools, Debian/Ubuntu: qdbus-qt6)."
if [[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]]; then
    ok "Running inside a Plasma session (${XDG_SESSION_TYPE:-unknown})"
    INSESSION=true
else
    warn "Not running inside a Plasma session" "Run this check from your Plasma desktop to test the live parts."
    INSESSION=false
fi
if $INSESSION && [[ -n $QDBUS ]]; then
    comp=$("$QDBUS" org.kde.KWin /KWin supportInformation 2>/dev/null | grep -m1 '^Compositing Type:' | cut -d: -f2 | xargs)
    case $comp in
        *OpenGL*) ok "Compositor uses $comp (needed for the animations)" ;;
        "") warn "Could not ask KWin about the compositor" "Animations need OpenGL compositing (System Settings → Display → Compositor)." ;;
        *) bad "Compositor uses $comp" "The Starlane animations need OpenGL compositing (System Settings → Display → Compositor)." ;;
    esac
fi

# ------------------------------------------------------------------ files
section "Installed parts"
missing=0
for p in "color-schemes/Starlane.colors:colour schemes" \
         "plasma/desktoptheme/starlane:Plasma style" \
         "plasma/wallpapers/com.starlane.space:animated wallpaper" \
         "plasma/plasmoids/com.starlane.telemetry:Telemetry widget" \
         "plasma/plasmoids/com.starlane.chrono:Chrono widget" \
         "plasma/plasmoids/com.starlane.control:Control widget" \
         "plasma/look-and-feel/com.starlane.desktop:Global Theme" \
         "kwin/effects/starlanewarp:Warp animation" \
         "kwin/effects/starlanedock:Dock Beam animation" \
         "kwin/effects/starlaneholo:Holo animation" \
         "wallpapers/com.starlane.still.starlane:still wallpapers" \
         "konsole/Starlane.profile:Konsole profile"; do
    path=${p%%:*}; name=${p#*:}
    if [[ -e $DATA/$path ]]; then ok "$name"; else bad "$name is missing" "Run ./starlane-install.sh again."; missing=1; fi
done
fonts=$(fc-list 2>/dev/null)
if grep -qi orbitron <<<"$fonts" && grep -qi rajdhani <<<"$fonts"; then ok "Fonts (Exo 2, Rajdhani, Orbitron)"
else bad "Starlane fonts not found" "Run ./starlane-install.sh again, then log out and back in."; fi
command -v starlane-ctl >/dev/null && ok "starlane-ctl command" \
    || warn "starlane-ctl is not on your PATH" "Add ~/.local/bin to PATH, or call $DATA/plasma/plasmoids/com.starlane.control/contents/code/starlane-ctl"

# ------------------------------------------------------------------ active look
section "Active look"
scheme=$(rc --file kdeglobals --group General --key ColorScheme)
if [[ $scheme == Starlane* ]]; then ok "Colour scheme: $scheme"
else bad "Colour scheme is '$scheme', not Starlane" "Pick a Starlane entry in System Settings → Global Theme, or run: starlane-ctl scheme StarlaneMidnight"; fi
lnf=$(rc --file kdeglobals --group KDE --key LookAndFeelPackage)
[[ $lnf == com.starlane.* ]] && ok "Global Theme: $lnf" \
    || warn "Global Theme is '${lnf:-Breeze}'" "Pick a Starlane entry in System Settings → Global Theme (this restores everything)."
style=$(rc --file plasmarc --group Theme --key name)
[[ $style == starlane ]] && ok "Plasma style: starlane" \
    || bad "Plasma style is '${style:-default}'" "Pick a Starlane entry in System Settings → Global Theme."

if $INSESSION && [[ -n $QDBUS ]]; then
    walls=$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
        "print(desktops().filter(d => d.screen >= 0).map(d => d.wallpaperPlugin).join(','))" 2>/dev/null)
    if [[ -z $walls ]]; then warn "Could not read the wallpaper" "Plasma did not answer; try again in a moment."
    elif [[ $walls != *com.starlane.* && $walls != *org.kde.image* ]]; then
        warn "Wallpaper is not Starlane ($walls)" "Right-click the desktop → Desktop and Wallpaper → Wallpaper type: Starlane Space."
    elif [[ $walls == *org.kde.image* ]]; then
        warn "At least one screen uses an image wallpaper" "Fine if you chose a Starlane still on purpose; otherwise pick 'Starlane Space' as wallpaper type."
    else ok "Animated wallpaper on every screen"; fi

    for fx in starlanewarp:Warp starlanedock:"Dock Beam" starlaneholo:Holo; do
        id=${fx%%:*}; name=${fx#*:}
        loaded=$("$QDBUS" org.kde.KWin /Effects isEffectLoaded "$id" 2>/dev/null)
        if [[ $loaded == true ]]; then ok "Animation running: $name"
        else warn "Animation not running: $name" "Turn it on with: starlane-ctl warp on  (or System Settings → Window Management → Desktop Effects)"; fi
    done
fi

# ------------------------------------------------------------------ login + boot
section "Login screen and boot (optional, installed with sudo)"
if command -v sddm >/dev/null; then
    if [[ -d /usr/share/sddm/themes/starlane ]]; then
        cur=$(grep -h -A20 '^\[Theme\]' /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null | grep -m1 '^Current=' | cut -d= -f2)
        [[ $(grep -rh '^Current=' /etc/sddm.conf /etc/sddm.conf.d/ 2>/dev/null | tail -1) == "Current=starlane" || $cur == starlane ]] \
            && ok "Login screen installed and selected" \
            || warn "Login screen installed but not selected" "Run: sudo ./system-install.sh"
    else
        warn "Login screen not installed" "Optional. Run: sudo ./system-install.sh"
    fi
else
    ok "No SDDM (login screen part skipped)"
fi
if command -v plymouth-set-default-theme >/dev/null; then
    pt=$(plymouth-set-default-theme 2>/dev/null)
    if [[ $pt == starlane ]]; then
        ok "Boot splash selected"
        grep -qw splash /proc/cmdline && ok "'splash' is on the kernel command line" \
            || warn "'splash' is missing from the kernel command line" "Add 'splash' (and 'quiet') to your boot entry, or the splash will not show."
    else
        warn "Boot splash not selected (current: ${pt:-none})" "Optional. Run: sudo ./system-install.sh"
    fi
else
    ok "No Plymouth (boot splash part skipped)"
fi

# ------------------------------------------------------------------ summary
echo
if (( FAIL == 0 && WARN == 0 )); then echo "${G}${B}All good — Starlane is installed and running.${N}"
elif (( FAIL == 0 )); then echo "${Y}${B}Working, with $WARN note(s) above.${N}"
else echo "${R}${B}$FAIL problem(s) and $WARN note(s) found — see the arrows above for fixes.${N}"; fi
exit $(( FAIL > 0 ))
