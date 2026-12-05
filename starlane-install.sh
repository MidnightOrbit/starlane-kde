#!/usr/bin/env bash
# ┌──────────────────────────────────────────────────────────────────────────┐
# │  STARLANE — deep-space HUD theme for KDE Plasma 6                        │
# │  Installs: animated wallpaper, Plasma style, colours, widgets, splash,   │
# │  window animations, Konsole profile, panels, and (optionally, sudo)      │
# │  the SDDM login screen, Plymouth boot splash and Limine boot menu.       │
# └──────────────────────────────────────────────────────────────────────────┘
#
#   ./starlane-install.sh               full install (asks before the sudo part)
#   ./starlane-install.sh --keep-panels restyle existing panels instead of
#                                       building the Starlane panel layout
#   ./starlane-install.sh --no-system   skip login screen / boot splash
#   ./starlane-install.sh --system-only only the login screen / boot splash
#   ./starlane-install.sh --uninstall   restore your previous desktop
#   ./starlane-install.sh --palette Midnight   start with a colour scheme:
#                                       Starlane, Midnight, Solar, Crimson, Emerald, Glacier
#   ./starlane-install.sh -y            don't ask questions
set -euo pipefail

SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/starlane"
BACKUPS="$STATE/backups"
CONFIG_FILES=(kdeglobals plasmarc kwinrc kscreenlockerrc ksplashrc kcminputrc breezerc konsolerc
              plasma-org.kde.plasma.desktop-appletsrc plasmashellrc)

REBUILD_PANELS=true; DO_USER=true; DO_SYSTEM=ask; ASSUME_YES=false; UNINSTALL=false; PALETTE=Starlane
while [[ $# -gt 0 ]]; do
    a=$1; shift
    case "$a" in
        --palette)     PALETTE=${1:-Starlane}; shift ;;
        --keep-panels) REBUILD_PANELS=false ;;
        --no-system)   DO_SYSTEM=no ;;
        --system-only) DO_USER=false; DO_SYSTEM=yes ;;
        --uninstall)   UNINSTALL=true ;;
        -y|--yes)      ASSUME_YES=true ;;
        -h|--help)     sed -n '2,17p' "$0"; exit 0 ;;
        *) echo "Unknown option: $a"; exit 1 ;;
    esac
done
PALETTE=${PALETTE,,}; PALETTE=${PALETTE#starlane}; PALETTE="Starlane${PALETTE^}"
[[ -f "$SRC/colors/$PALETTE.colors" ]] || { echo "Unknown palette. Choose: Starlane Midnight Solar Crimson Emerald Glacier"; exit 1; }

c_t=$'\e[38;2;95;211;223m'; c_a=$'\e[38;2;240;166;74m'; c_r=$'\e[38;2;224;103;95m'; c_d=$'\e[38;2;125;144;166m'; c_0=$'\e[0m'
say()  { printf '%s▸%s %s\n' "$c_t" "$c_0" "$*"; }
note() { printf '  %s%s%s\n' "$c_d" "$*" "$c_0"; }
warn() { printf '%s!%s %s\n' "$c_a" "$c_0" "$*"; }
die()  { printf '%s✗%s %s\n' "$c_r" "$c_0" "$*"; exit 1; }
ask()  { $ASSUME_YES && return 0; read -rp "$(printf '%s?%s %s [y/N] ' "$c_a" "$c_0" "$1")" r; [[ ${r,,} == y* ]]; }

printf '\n%s   S T A R L A N E%s   %sdeep-space HUD theme for Plasma 6%s\n\n' "$c_t" "$c_0" "$c_d" "$c_0"

# ------------------------------------------------------------------ helpers
QDBUS=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)

wait_for_plasmashell() {
    for _ in $(seq 1 40); do
        "$QDBUS" org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && return 0
        sleep 0.5
    done
    return 1
}

restart_plasmashell() {
    if systemctl --user is-active -q plasma-plasmashell 2>/dev/null; then
        systemctl --user restart plasma-plasmashell
    else
        (kquitapp6 plasmashell >/dev/null 2>&1 || pkill -x plasmashell || true)
        sleep 1; (setsid plasmashell >/dev/null 2>&1 &)
    fi
    sleep 2; wait_for_plasmashell || warn "plasmashell did not come back on D-Bus yet"
}

# ------------------------------------------------------------------ uninstall
if $UNINSTALL; then
    last=$(ls -1d "$BACKUPS"/* 2>/dev/null | sort | tail -1 || true)
    [[ -n $last ]] || die "No Starlane backup found in $BACKUPS"
    say "Restoring desktop configuration from $last"
    for f in "${CONFIG_FILES[@]}"; do
        if [[ -f "$last/$f" ]]; then cp "$last/$f" "$CONF/$f"
        elif [[ -f "$last/.absent-$f" ]]; then rm -f "$CONF/$f"; fi
    done
    say "Removing Starlane components"
    rm -rf "$DATA/plasma/wallpapers/com.starlane.space" "$DATA/plasma/plasmoids/com.starlane.telemetry" \
           "$DATA/plasma/plasmoids/com.starlane.chrono" "$DATA/plasma/plasmoids/com.starlane.control" \
           "$DATA"/plasma/look-and-feel/com.starlane.* "$DATA"/wallpapers/com.starlane.still.* \
           "$DATA"/color-schemes/Starlane*.colors "$DATA"/konsole/Starlane*.colorscheme "$HOME/.local/bin/starlane-ctl" \
           "$DATA/plasma/desktoptheme/starlane" "$DATA"/kwin/effects/starlane* \
           "$DATA/color-schemes/Starlane.colors" "$DATA/konsole/Starlane.colorscheme" "$DATA/konsole/Starlane.profile" \
           "$DATA/icons/hicolor/scalable/apps/starlane.svg"
    "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    restart_plasmashell
    say "Desktop restored. Fonts were left in $DATA/fonts/starlane."
    if [[ -d /usr/share/sddm/themes/starlane || -d /usr/share/plymouth/themes/starlane ]]; then
        if ask "Also restore the previous login screen / boot splash (sudo)?"; then
            sudo "$SRC/system-install.sh" --undo
        else
            note "Later: sudo $SRC/system-install.sh --undo"
        fi
    fi
    exit 0
fi

# ------------------------------------------------------------------ user part
if $DO_USER; then
    # ---- preflight
    command -v plasmashell >/dev/null || die "KDE Plasma is not installed."
    pv=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -1)
    [[ ${pv:-0} -ge 6 ]] || die "Plasma 6 is required (found: $(plasmashell --version 2>/dev/null))."
    for tool in kwriteconfig6 plasma-apply-colorscheme plasma-apply-desktoptheme; do
        command -v $tool >/dev/null || die "Missing $tool (part of Plasma 6)."
    done
    [[ -n $QDBUS ]] || die "Missing qdbus6 (package: qt6-tools / qdbus-qt6)."
    [[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] || warn "Not running inside a Plasma session — files will be installed, but run this again from Plasma to apply."

    # ---- backup
    stamp=$(date +%Y%m%d-%H%M%S); B="$BACKUPS/$stamp"; mkdir -p "$B"
    for f in "${CONFIG_FILES[@]}"; do
        if [[ -f "$CONF/$f" ]]; then cp "$CONF/$f" "$B/"; else touch "$B/.absent-$f"; fi
    done
    say "Backed up your current desktop settings"; note "$B"

    # ---- files
    say "Installing fonts and theme components"
    mkdir -p "$DATA/fonts/starlane"; cp "$SRC"/fonts/*.ttf "$SRC"/fonts/OFL-*.txt "$DATA/fonts/starlane/"
    fc-cache -f "$DATA/fonts/starlane" >/dev/null 2>&1 || true
    "$SRC/install.sh" >/dev/null

    # ---- hardware sensors for the telemetry widget
    say "Detecting hardware sensors"
    GPU="gpu/gpu0"; DISK=""; FANS=""
    if command -v kstatsviewer >/dev/null; then
        list=$(timeout 10 kstatsviewer --list 2>/dev/null || true)
        gpus=$(grep -oE '^gpu/gpu[0-9]+ ' <<<"$list" | tr -d ' ' | sort -u || true)
        if [[ -n $gpus ]]; then
            # prefer the GPU with the most video memory (the dedicated card)
            best=""; bestv=-1
            for g in $gpus; do
                v=$(timeout 4 kstatsviewer "$g/totalVram" 2>/dev/null | awk 'NR==1{print int($2)}')
                [[ ${v:-0} -gt $bestv ]] && { best=$g; bestv=${v:-0}; }
            done
            GPU=$best
        fi
        DISK=$(grep -oE '^lmsensors/nvme[^ ]*/temp1 ' <<<"$list" | head -1 | tr -d ' ' || true)
        [[ -n $DISK ]] || DISK=$(grep -oE '^lmsensors/drivetemp[^ ]*/temp1 ' <<<"$list" | head -1 | tr -d ' ' || true)
        fan_ids=$(grep -oE '^lmsensors/[^ ]*/fan[0-9]+ ' <<<"$list" | tr -d ' ' || true)
        if [[ -n $fan_ids ]]; then
            # keep the fans that are actually spinning
            FANS=$(timeout 5 kstatsviewer $fan_ids 2>/dev/null | awk '$2+0 > 0 && !seen[$1]++ {print $1}' | paste -sd, - || true)
        fi
    else
        warn "kstatsviewer not found — using default sensor names"
    fi
    note "GPU: ${GPU:-none}   disk temp: ${DISK:-none}   fans: ${FANS:-none}"

    # ---- apply look
    say "Applying colours, Plasma style, effects, splash and lock screen"
    STARLANE_PALETTE=$PALETTE "$SRC/apply.sh" --no-layout >/dev/null
    note "Colour scheme: $PALETTE"

    # ---- layout (needs a fresh plasmashell so new widget code is loaded)
    if [[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]]; then
        say "Restarting Plasma"
        restart_plasmashell
        if $REBUILD_PANELS; then say "Building Starlane panels and desktop widgets"; else say "Restyling your panels and adding desktop widgets"; fi
        script=$(sed -e "s#@@GPU@@#$GPU#" -e "s#@@DISK@@#$DISK#" -e "s#@@FANS@@#$FANS#" \
                     -e "s#@@REBUILD@@#$REBUILD_PANELS#" "$SRC/layout.js")
        "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script" >/dev/null
    fi
    say "Desktop done."
fi

# ------------------------------------------------------------------ system part
if [[ $DO_SYSTEM != no ]]; then
    echo
    note "Optional: login screen (SDDM), boot splash (Plymouth) and boot menu (Limine)."
    note "This needs sudo and rebuilds your initramfs."
    if [[ $DO_SYSTEM == yes ]] || ask "Install the login screen and boot splash now?"; then
        sudo "$SRC/system-install.sh"
    else
        note "Later: sudo $SRC/system-install.sh"
    fi
fi

echo
say "All set. Log out and back in once so every app picks up the new window style."
note "Switch colour schemes and presets from the Starlane button in the top bar."
note "Check everything works: $SRC/starlane-check.sh"
note "Undo any time: $SRC/starlane-install.sh --uninstall"
