# Starlane — a deep-space theme for KDE Plasma 6

![Starlane Midnight](art/screenshot.jpg)

An animated space desktop: a drifting nebula, parallax stars, a gas giant, starlane traffic
and the occasional ship dropping out of hyperspace. HUD-style panels, temperature widgets,
custom window animations, a matching login screen and boot splash. Six colour palettes.

![The six palettes](art/palettes.jpg)

## Install

Download `starlane-1.1.tar.gz` from the [Releases](../../releases) page, then:

```bash
tar xf starlane-1.1.tar.gz
cd starlane
./starlane-install.sh
```

That's it. The installer backs up your current settings first and asks before anything that
needs your password (the login screen and boot splash). Log out and back in once when it's done.

Start in a different palette: `./starlane-install.sh --palette midnight`
(starlane, midnight, solar, crimson, emerald, glacier).

**You need:** KDE Plasma 6 (Wayland or X11) with OpenGL compositing (the default).
The login screen, boot splash and boot menu are optional and used only if you have
SDDM, Plymouth or Limine.

## Use it

- **Change palette:** click the Starlane button in the top bar, or pick a Starlane entry in
  *System Settings → Global Theme*.
- **Wallpaper and performance presets:** in the same Starlane button (Cinematic, Balanced, Eco).
- **From a terminal:** `starlane-ctl scheme StarlaneSolar`, `starlane-ctl preset eco`,
  `starlane-ctl warp off` (back to the normal KDE animations).

## Check your install

```bash
./starlane-check.sh
```

It checks every part, changes nothing, needs no password, and prints a fix next to anything
that's wrong. Please include its output if you report a problem.

## Troubleshooting

| Problem | Fix |
|---|---|
| Everything turned white / plain | Another Global Theme was applied. Pick a **Starlane** entry in *System Settings → Global Theme*. |
| Windows still have old borders or colours | Log out and back in. |
| Wallpaper is black or static | Right-click the desktop → *Desktop and Wallpaper* → Wallpaper type **Starlane Space**. |
| Animations missing | `starlane-ctl warp on`, and make sure compositing is on (*System Settings → Display → Compositor*). |
| Fan feels busy / GPU warm | Starlane button → **Eco** preset (fewer frames, no hyperspace jumps). |
| No boot splash | Your kernel command line needs `splash`. Run `./starlane-check.sh` to see. |
| Something else | Run `./starlane-check.sh` and follow the arrows. |

## Uninstall

```bash
./starlane-install.sh --uninstall
```

Restores the settings you had before Starlane and removes its files. It asks before
undoing the login screen and boot splash.

## Screen sizes

Works at 1080p, 1440p and 4K, with or without display scaling. The login screen and boot
splash scale themselves to each monitor; two or more side-by-side monitors share one
panoramic wallpaper.

## For tinkerers

Everything is generated from the sources in this repo:

| What | Where | Rebuild with |
|---|---|---|
| Colour schemes, Konsole colours | `colors/`, `konsole/` | `build/gen_variants.py` |
| Wallpaper shader (3 passes) | `wallpaper/com.starlane.space` | `build/build_shaders.py` (needs `qsb`) |
| Plasma style SVGs | `plasma-theme/starlane` | `build/gen_plasma_svgs.py` |
| Window animations | `kwin/effects/starlane*`, shader in `kwin/shader-src` | `build/gen_effect_shaders.py` |
| Still wallpapers (1080p / 1440p / 4K) | `stills/` | `build/render_stills.py` (needs a running session) |
| Global Themes + previews | `lookandfeel/` | `build/gen_lookandfeel.py` |
| Boot splash art, boot menu wallpaper | `plymouth/`, `limine/` | `build/gen_boot_assets.py` |
| Login screen | `sddm/starlane` | — |
| Release archive | `dist/` | `./make-dist.sh` |

## License

GPL-3.0-or-later (see `LICENSE`). The window animations build on KWin effects
(GPL-2.0-or-later). Fonts: Exo 2, Rajdhani, Orbitron — SIL Open Font License (`fonts/OFL-*.txt`).
All artwork is original.
