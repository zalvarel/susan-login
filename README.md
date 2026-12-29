# Susan Login

An animated SDDM login theme for Arch Linux with a day and a night mode. It switches by the clock, or you can flip it by hand.

| Day | Night |
| --- | --- |
| ![Day mode](preview-day.png) | ![Night mode](preview-night.png) |

## Features

- **Day and night mode.** It follows the clock (`DayStart` / `NightStart`), or you can lock it to one mode. A toggle in the top-right corner switches between them.
- **Animated illustration.** In the day, clouds drift past and light glints on the lake. At night, stars twinkle, a shooting star crosses every 8–15 seconds, and the torii lantern pulses.
- **Moving background.** Two layers of fog drift across it, it zooms in and out very slowly, and it shifts a little when you move the mouse.
- **Intro and feedback animations.** The clock, card and buttons slide in. The field shakes when the password is wrong, and the button pulses while SDDM checks it.
- **One switch for all motion.** Set `Animations=false` to turn every animation off. The screen still looks the same, it just doesn't move.
- **Practical bits.** You can show or hide the password. Suspend, Restart and Shutdown buttons appear when the system allows them. A user switcher and a session switcher appear only when there is more than one user or session.
- **Scales to any resolution.** The layout is designed at 1672×941 and scaled to fit the screen.

## Requirements

- **SDDM with the Qt6 greeter** (`sddm-greeter-qt6`). On Arch, the `sddm` package (0.21+) ships it.
- **Qt 6 QtQuick** (`qt6-declarative`).
- *Optional, only to regenerate the assets in `tools/`:* ImageMagick 7 (`magick`).

This theme will not work with the old Qt5 greeter (`sddm-greeter`).

## Preview

You can test the theme without installing it and without logging out:

```bash
bash install.sh preview
```

This opens the theme in a window with `sddm-greeter-qt6 --test-mode`. In test mode you cannot actually log in. SDDM may also hide the Suspend / Restart / Shutdown buttons there, because no daemon is running to report what the system can do.

## Install

```bash
git clone https://github.com/zalvarel/susan-login.git
cd susan-login
bash install.sh install
```

The installer:

1. copies the theme to `/usr/share/sddm/themes/susan-login/`,
2. writes `/etc/sddm.conf.d/zz-susan-login.conf` with `[Theme] Current=susan-login`,
3. if `/etc/sddm.conf` also sets `Current=` (that file overrides `sddm.conf.d`), backs it up to `/etc/sddm.conf.before-susan-login` and points it to this theme.

The theme appears after you log out or restart.

## Uninstall

```bash
bash install.sh uninstall
```

This removes the theme folder and the drop-in file. It also restores `/etc/sddm.conf` from the backup if one was made, so your previous theme is active again.

## Configuration (`theme.conf`)

Edit `theme.conf` before you install, or edit `/usr/share/sddm/themes/susan-login/theme.conf` afterwards.

```ini
[General]
Animations=true       # true = animations on, false = all animations off (same look, no motion)
Mode=auto             # auto = follow the clock, day = always day, night = always night
DayStart=6            # hour (0-23) when day mode starts
NightStart=18         # hour (0-23) when night mode starts
Greeting=Welcome back!
LoginText=Masuk       # text on the login button
```

| Key | Values | Default |
| --- | --- | --- |
| `Animations` | `true` / `false` | `true` |
| `Mode` | `auto` / `day` / `night` | `auto` |
| `DayStart` | `0`–`23` | `6` |
| `NightStart` | `0`–`23` | `18` |
| `Greeting` | any text | `Welcome back!` |
| `LoginText` | any text | `Masuk` |

## Recovery from a TTY

If the login screen is broken or blank after installing, you can switch to a text console:

1. Press **Ctrl + Alt + F3** (or F2–F6) and log in with your username and password.
2. Uninstall the theme:

   ```bash
   cd /path/to/susan-login
   bash install.sh uninstall
   ```

   If the repo folder is not available, undo the change by hand:

   ```bash
   sudo rm -rf /usr/share/sddm/themes/susan-login /etc/sddm.conf.d/zz-susan-login.conf
   # only if this backup exists:
   sudo mv /etc/sddm.conf.before-susan-login /etc/sddm.conf
   ```

3. Restart SDDM. This ends any graphical session that is still running.

   ```bash
   sudo systemctl restart sddm
   ```

To read the error before you uninstall, run `journalctl -b -u sddm`.

## Project layout

```
Main.qml              the theme (single QML file)
theme.conf            settings
metadata.desktop      SDDM theme metadata
install.sh            preview / install / uninstall
assets/               images used by the theme
fonts/                Bebas Neue and Inter, with their OFL license files
tools/                scripts that generate or clean up assets (need ImageMagick 7)
  make-fog.sh           builds assets/fog-1.png and fog-2.png
  make-art-fx.sh        builds the small fx-*.png effect textures
  remove-static-stars.sh  removes the static shooting star from the illustrations
  original/             original illustrations used by remove-static-stars.sh
```

## License and credits

- **Code** (QML, shell scripts, config) is released under the [MIT License](LICENSE).
- **Fonts:** [Bebas Neue](https://github.com/dharmatype/Bebas-Neue) (© 2010 Dharma Type) and [Inter](https://github.com/rsms/inter) (© 2020 The Inter Project Authors). Both are licensed under the SIL Open Font License 1.1. See `fonts/OFL-BebasNeue.txt` and `fonts/OFL-Inter.txt`.
- **Illustrations:** the day and night artwork and backgrounds were made with the help of AI image generation.
- **Arch Linux logo:** the Arch Linux name and logo are trademarks of their respective owner. This project is not official and is not affiliated with or endorsed by Arch Linux.

---

## Ringkasan (Bahasa Indonesia)

**Susan Login** adalah tema login SDDM beranimasi untuk Arch Linux, dengan mode siang dan malam. Mode bisa mengikuti jam atau diganti lewat tombol di pojok kanan atas.

- **Fitur:** ilustrasi hidup (awan, kilau danau, bintang berkedip, bintang jatuh, lentera torii), kabut berlapis, latar yang ikut gerak mouse, animasi pembuka, tombol lihat/sembunyikan password, serta tombol Suspend/Restart/Shutdown. `Animations=false` mematikan semua animasi tanpa mengubah tampilan.
- **Kebutuhan:** SDDM dengan greeter Qt6 (`sddm-greeter-qt6`) dan `qt6-declarative`. ImageMagick 7 hanya perlu untuk skrip di `tools/`.
- **Preview tanpa memasang:** `bash install.sh preview`
- **Pasang:** `bash install.sh install`. Tema aktif setelah logout atau restart.
- **Hapus:** `bash install.sh uninstall`. Tema lama aktif lagi.
- **`theme.conf`:** `Animations` (true/false), `Mode` (auto/day/night), `DayStart` dan `NightStart` (jam 0–23), `Greeting`, `LoginText`.
- **Pemulihan lewat TTY:** tekan Ctrl+Alt+F3 lalu login. Jalankan `bash install.sh uninstall` dari folder repo, atau hapus `/usr/share/sddm/themes/susan-login` dan `/etc/sddm.conf.d/zz-susan-login.conf`, lalu kembalikan `/etc/sddm.conf.before-susan-login` kalau ada. Setelah itu jalankan `sudo systemctl restart sddm`.
- **Lisensi:** kode memakai MIT. Font memakai SIL OFL 1.1. Ilustrasi dibuat dengan bantuan AI. Logo Arch Linux adalah merek dagang pemiliknya, dan proyek ini tidak resmi.
