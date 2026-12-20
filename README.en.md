# rekordbox-linux-kit

*[Version française](README.md)*

An install kit for **rekordbox 7** on **Arch Linux and derivatives** (CachyOS, Manjaro, EndeavourOS), with a **Pioneer DDJ-400**.

The kit installs a patched Wine built for rekordbox, using the [MrNorm/rekordbox-wine](https://github.com/MrNorm/rekordbox-wine) project. It then adds the settings needed for comfortable use. rekordbox itself is **not** included. It is proprietary software, downloaded from rekordbox.com during installation, and you sign in with your own AlphaTheta account.

![rekordbox 7.3 on CachyOS with this kit](docs/screenshot.png)

*rekordbox 7.3.0 on CachyOS, installed with this kit (125% UI scaling).*

## Installation

```bash
git clone https://github.com/Roytibs/rekordbox-linux-kit.git
cd rekordbox-linux-kit
./install.sh
```

The script asks for your `sudo` password when it needs it: to install packages, to install the built package and to change kernel module settings. Do not run it as root. The build takes 10 to 60 minutes, depending on your CPU.

| Option | Effect |
|---|---|
| `--installer FILE` | install this rekordbox zip or exe instead of downloading the latest one |
| `--dpi N` | UI scaling: 96 = 100%, 120 = 125% (default), 144 = 150% |
| `--skip-build` | do not rebuild if a rekordbox-wine package is already installed |
| `--rebuild` | force a rebuild |
| `-y` | ask no questions |

Then start **rekordbox (Wine)** from your application menu, or run `rekordbox-wine`.

*The scripts print their messages in French.*

## What the kit does

1. **The `rekordbox-wine` package**
   - It is built from the upstream repository, **pinned to a reviewed commit** (`UPSTREAM_COMMIT` in `kit.conf`).
   - It ships its own Wine 11.18 (wine-staging) with ten required fixes: a display that no longer freezes, DDJ-400 audio and MIDI, menus and USB export.
   - Your system Wine is neither used nor modified.
2. **System settings for the controller**
   - It unloads the `snd_seq_dummy` module ("Midi Through") if it is loaded. Otherwise rekordbox binds to this virtual port instead of the DDJ-400.
   - It loads `ntsync` and reloads the udev rules.
3. **rekordbox**, downloaded and installed into `~/.local/share/rekordbox-wine/prefix`.
4. **`tweaks.sh`**, the prefix settings, which you can rerun at any time:
   - **Microsoft fonts** (Arial, Verdana, Tahoma). Without Arial, deck BPM and time readouts are truncated ("128....").
   - **UI scaling** (`HKCU\Control Panel\Desktop\LogPixels`). The `HKCU\Software\Wine\Fonts\LogPixels` key is deliberately removed: it scales text a second time, and the text overflows its boxes.
   - **An icon** extracted from `rekordbox.exe`, plus a user menu entry. The package does not provide one.

## Useful commands

```bash
./tweaks.sh --dpi 144        # change UI scaling (rekordbox closed)
./tweaks.sh --icon           # redo the icon after a rekordbox update
rekordbox-wine --check       # full diagnostics
./uninstall.sh               # remove the package and settings (keeps your data)
./uninstall.sh --purge       # remove everything, including the prefix and your rekordbox data
```

## Good to know

- **Close rekordbox before running `tweaks.sh`.** winetricks waits until every Wine program in the prefix has exited.
- **Two expected warnings in `rekordbox-wine --check`.** They are about `ntsync` and the udev rule missing from `/etc`. The package installs them under `/usr/lib`, which is fine.
- **Controller not recognized?** Unplug it and plug it back in once. If `snd_seq_dummy` could not be unloaded, reboot.
- **Frame rate.** rekordbox caps itself at about 60 fps while playing and 30 fps when idle, whatever your monitor's refresh rate. This is not a Wine limit: measured on a 180 Hz monitor, Wine was providing 180 Hz.
- **USB export.** Export works, but the upstream project has not yet confirmed a Wine-exported stick on a real CDJ. **Test your stick before a gig.** Format it as FAT32, and unmount it properly before unplugging.
- **rekordbox versions.** Upstream validated 7.2.17 and 7.2.18. 7.3.0 works here, with the DDJ-400 recognized.
- **Updating the patched Wine.** Review the upstream diff, change `UPSTREAM_COMMIT` in `kit.conf`, then run `./install.sh --rebuild`.

## License

Kit scripts: MIT. The Wine patches belong to the upstream project (LGPL-2.1+). The kit does not redistribute them: it builds them from their source. rekordbox is a trademark of AlphaTheta, and this kit is not affiliated with AlphaTheta or Pioneer DJ.
