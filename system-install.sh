#!/usr/bin/env bash
# Starlane — system-level parts (needs root): SDDM login, Plymouth boot splash, Limine boot menu.
#   sudo ./system-install.sh               install
#   sudo ./system-install.sh --undo        restore the previous login/boot theme
#   sudo ./system-install.sh --sync-colors copy the user's current Starlane palette to the login screen
set -euo pipefail
SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }
STATE=/var/lib/starlane-theme; mkdir -p "$STATE"
SDDM_THEME=/usr/share/sddm/themes/starlane

# whose colour scheme to mirror
if [[ -n ${PKEXEC_UID:-} ]]; then USERNAME=$(getent passwd "$PKEXEC_UID" | cut -d: -f1)
else USERNAME=${SUDO_USER:-root}; fi
USERHOME=$(getent passwd "$USERNAME" | cut -d: -f6)

find_limine_conf() {
    for f in /boot/limine.conf /boot/limine/limine.conf /boot/EFI/limine/limine.conf /efi/limine.conf /boot/efi/limine.conf; do
        [[ -f $f ]] && { echo "$f"; return; }
    done
}

rebuild_initramfs() {
    if command -v limine-mkinitcpio >/dev/null; then limine-mkinitcpio
    elif command -v mkinitcpio >/dev/null; then /usr/bin/mkinitcpio -P
    elif command -v dracut >/dev/null; then dracut --regenerate-all --force
    elif command -v update-initramfs >/dev/null; then update-initramfs -u -k all
    else echo "  ! Could not find an initramfs tool — rebuild it yourself so Plymouth picks up the theme."; fi
}

rgb2hex() { IFS=, read -r r g b <<<"$1"; printf '#%02x%02x%02x' "$r" "$g" "$b"; }

write_login_palette() {
    [[ -d $SDDM_THEME ]] || return 0
    local kg="$USERHOME/.config/kdeglobals"
    rd() { kreadconfig6 --file "$kg" --group Colors:Window --key "$1" 2>/dev/null || true; }
    local a b c t d
    a=$(rd DecorationFocus); b=$(rd ForegroundNeutral); c=$(rd ForegroundVisited); t=$(rd ForegroundNormal); d=$(rd ForegroundInactive)
    [[ -n $a ]] || { echo "  (no colour scheme found for $USERNAME — login keeps the default palette)"; return 0; }
    cat > "$SDDM_THEME/theme.conf" <<EOF
[General]
Use24Hour=true
accent=$(rgb2hex "$a")
accent2=$(rgb2hex "$b")
accent3=$(rgb2hex "$c")
text=$(rgb2hex "$t")
dim=$(rgb2hex "$d")
EOF
    # matching 4K still as the backdrop shown while the animated scene starts
    local scheme id still
    scheme=$(kreadconfig6 --file "$kg" --group General --key ColorScheme 2>/dev/null || true)
    id=$(tr '[:upper:]' '[:lower:]' <<<"${scheme#Starlane}"); id=${id:-starlane}
    for still in "$USERHOME/.local/share/wallpapers/com.starlane.still.$id/contents/images/3840x2160.jpg" \
                 "$SRC/stills/com.starlane.still.$id/contents/images/3840x2160.jpg"; do
        [[ -f $still ]] && { cp "$still" "$SDDM_THEME/backdrop.jpg"; break; }
    done
    echo "SDDM: login screen palette synced with $USERNAME's colour scheme."
}

if [[ "${1:-}" == "--sync-colors" ]]; then
    write_login_palette; exit 0
fi

if [[ "${1:-}" == "--undo" ]]; then
    [[ -f $STATE/sddm.conf.bak ]] && cp "$STATE/sddm.conf.bak" /etc/sddm.conf && echo "SDDM theme restored."
    rm -f /etc/sddm.conf.d/zz-starlane.conf
    [[ -f $STATE/plymouth-theme ]] && command -v plymouth-set-default-theme >/dev/null \
        && plymouth-set-default-theme "$(cat $STATE/plymouth-theme)" && echo "Plymouth theme restored."
    lc=$(find_limine_conf || true)
    [[ -n $lc && -f $STATE/limine.conf.bak ]] && cp "$STATE/limine.conf.bak" "$lc" && echo "Limine config restored."
    rebuild_initramfs
    exit 0
fi

# ---- SDDM ------------------------------------------------------------------
if command -v sddm >/dev/null; then
    rm -rf "$SDDM_THEME"
    cp -r "$SRC/sddm/starlane" "$SDDM_THEME"
    write_login_palette
    if [[ -f /etc/sddm.conf ]] && grep -q '^\[Theme\]' /etc/sddm.conf; then
        # /etc/sddm.conf wins over sddm.conf.d, so edit it in place
        [[ -f $STATE/sddm.conf.bak ]] || cp /etc/sddm.conf "$STATE/sddm.conf.bak"
        if sed -n '/^\[Theme\]/,/^\[/p' /etc/sddm.conf | grep -q '^Current='; then
            sed -i '/^\[Theme\]/,/^\[/ s/^Current=.*/Current=starlane/' /etc/sddm.conf
        else
            sed -i '/^\[Theme\]/a Current=starlane' /etc/sddm.conf
        fi
    else
        mkdir -p /etc/sddm.conf.d
        printf '[Theme]\nCurrent=starlane\n' > /etc/sddm.conf.d/zz-starlane.conf
    fi
    echo "SDDM: theme 'starlane' installed and selected."
else
    echo "SDDM not installed — login screen skipped."
fi

# ---- Plymouth ----------------------------------------------------------------
PLY=false
if command -v plymouth-set-default-theme >/dev/null; then
    rm -rf /usr/share/plymouth/themes/starlane
    cp -r "$SRC/plymouth/starlane" /usr/share/plymouth/themes/starlane
    [[ -f $STATE/plymouth-theme ]] || plymouth-set-default-theme > "$STATE/plymouth-theme"
    plymouth-set-default-theme starlane
    PLY=true
    echo "Plymouth: theme 'starlane' selected."
    grep -qw splash /proc/cmdline || echo "  ! 'splash' is not on your kernel command line — add it to see the boot animation."
else
    echo "Plymouth not installed — boot splash skipped."
fi

# ---- Limine boot menu --------------------------------------------------------
LIMINE_CONF=$(find_limine_conf || true)
if [[ -n $LIMINE_CONF ]]; then
    ESP=$(dirname "$LIMINE_CONF")
    [[ -f $STATE/limine.conf.bak ]] || cp "$LIMINE_CONF" "$STATE/limine.conf.bak"
    mkdir -p "$ESP/starlane"
    cp "$SRC/limine/starlane-boot.jpg" "$ESP/starlane/starlane-boot.jpg"
    tmp=$(mktemp)
    grep -vE '^[[:space:]]*(wallpaper|wallpaper_style|backdrop|interface_branding|interface_branding_colour|interface_branding_color|term_palette|term_palette_bright|term_background|term_foreground|term_background_bright|term_foreground_bright|term_margin|term_margin_gradient|term_font_scale):|^# --- (end )?Starlane' \
        "$LIMINE_CONF" > "$tmp"
    {
        echo "# --- Starlane look ---"
        echo "wallpaper: boot():/starlane/starlane-boot.jpg"
        echo "wallpaper_style: stretched"
        echo "backdrop: 03050B"
        echo "interface_branding: S T A R L A N E"
        echo "interface_branding_colour: 6"
        echo "term_palette: 0a1120;e0675f;5fcf95;f0a64a;3aa6b9;a58be0;5fd3df;cfdeea"
        echo "term_palette_bright: 3a4a60;ff8a80;8ff0b8;ffc677;6fc8ea;c6b0ff;9fefff;ffffff"
        echo "term_background: 4003050B"
        echo "term_foreground: cfdeea"
        echo "term_margin_gradient: 40"
        echo "# --- end Starlane ---"
        cat "$tmp"
    } > "$LIMINE_CONF"
    rm -f "$tmp"
    echo "Limine: Starlane wallpaper and colours applied (backup in $STATE)."
else
    echo "Limine not found — boot menu skipped (GRUB/systemd-boot are left untouched)."
fi

$PLY && rebuild_initramfs
echo "Done. Reboot to see the new boot splash and login screen."
