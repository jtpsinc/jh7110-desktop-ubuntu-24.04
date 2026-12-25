# Lightweight desktop for the VisionFive 2 with Ubuntu 24.04

One script that turns a StarFive VisionFive 2 (JH7110) running Ubuntu 24.04 Server into a small
desktop on its HDMI port: **XFCE** on X11 with a **LightDM** login screen, a terminal, file manager,
text editor, image viewer, screenshots and the **GNOME Web** browser, set up to run well without a
GPU, plus the **PipeWire** sound server.

It needs the HDMI kernel from
**[jh7110-hdmi-ubuntu-24.04](https://github.com/jtpsinc/jh7110-hdmi-ubuntu-24.04)**: Ubuntu's own
kernel has no display driver for the JH7110.

**Why not Ubuntu 26.04?** It only runs on newer RISC-V processors (the RVA23 profile), which the
JH7110 is not, so 24.04 is the newest Ubuntu LTS for this board. Ubuntu supports it with security
updates until May 2029, and the HDMI kernel (7.4-rc7) is newer than the 7.0 that 26.04 was
released with. Don't run `do-release-upgrade`; see
[the details](https://github.com/jtpsinc/jh7110-hdmi-ubuntu-24.04#why-ubuntu-2404-and-not-2604).

![XFCE on a VisionFive 2 at 2560×1440](docs/screenshot.png)

## Status

Tested on a VisionFive 2 **v1.3B** (8 GB), Ubuntu 24.04.5, HDMI kernel 7.4.0-rc7-jh7110hdmi, at 2560×1440.

| | |
|---|---|
| Login screen on the HDMI monitor, every boot | ✅ |
| XFCE desktop, USB keyboard and mouse | ✅ responsive with the settings below |
| Memory | ✅ about 600 MB in use with the desktop idle; CPU under 1% |
| GNOME Web | ✅ loads pages with the settings below (first start 30–45 s) |
| GPU acceleration | ⚠️ experimental: see [jh7110-gpu-ubuntu-24.04](https://github.com/jtpsinc/jh7110-gpu-ubuntu-24.04), which also makes this desktop's X server draw with the GPU when its GPU kernel is running |
| Hardware video decoding | ⚠️ experimental, needs the GPU kernel: see [jh7110-video-ubuntu-24.04](https://github.com/jtpsinc/jh7110-video-ubuntu-24.04). By itself it decodes fast but shows only about 9 pictures per second of a 1080p video in a window; the next project changes that |
| Smooth video playback | ⚠️ experimental, needs the GPU kernel and the video decoder: see [jh7110-smooth-video-ubuntu-24.04](https://github.com/jtpsinc/jh7110-smooth-video-ubuntu-24.04) for 1080p and 4K in a window or full screen |
| Fifth core (SiFive S7) | ⚠️ experimental, for your own bare-metal program next to Linux; it doesn't make Ubuntu faster. Replaces the boot firmware, tested with the GPU kernel: see [jh7110-fifth-core-ubuntu-24.04](https://github.com/jtpsinc/jh7110-fifth-core-ubuntu-24.04) |
| Sixth core (SiFive E24) | ⚠️ experimental, for your own bare-metal program next to Linux; it doesn't make Ubuntu faster. Needs the GPU kernel, changes no boot file: see [jh7110-sixth-core-ubuntu-24.04](https://github.com/jtpsinc/jh7110-sixth-core-ubuntu-24.04) |
| Sound | ✅ through HDMI (the default output), with the panel's volume control. Needs the HDMI kernel package `-2jh7110hdmi` or later, or the GPU kernel package `-2jh7110gpu` or later: see [HDMI audio](https://github.com/jtpsinc/jh7110-hdmi-ubuntu-24.04#hdmi-audio). The board's headphone jack is offered as a second output, but wasn't listened to |
| Uninstall | The rollback test uses temporary files and simulated package removal. Review apt’s proposed changes on the board. |

## Install

On the board, booted into the HDMI kernel, with a monitor, USB keyboard and mouse connected:

```sh
sudo apt-get install -y git
git clone https://github.com/jtpsinc/jh7110-desktop-ubuntu-24.04.git
cd jh7110-desktop-ubuntu-24.04
sudo ./install-desktop.sh
```

It downloads about 125 MB of Ubuntu packages (about 250 packages, about 480 MB installed, no
"recommends"), takes 10–20 minutes, and then shows the login screen on the monitor. Log in with
your normal Ubuntu user. Running the script again is safe; if someone is logged in to the desktop
it doesn't restart the login screen unless you add `--restart`.

**Installed an earlier version** (without sound)? `git pull`, run `sudo ./install-desktop.sh`
again (it adds the 27 sound packages, about 6 MB), then log out and back in.

## What it changes, and why

Without a GPU, everything on screen is drawn by the CPU. The defaults assume a GPU, so the script
adjusts a few things:

| File | What it does | Why |
|---|---|---|
| `/etc/X11/xorg.conf.d/20-jh7110-display.conf` | X uses the `modesetting` driver with no glamor (`AccelMethod none`) and a shadow buffer (`ShadowFB`) | glamor would run OpenGL on the CPU. The shadow buffer draws in normal memory and copies only changed areas to the display buffer |
| `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml` | XFCE window compositing (shadows, transparency) off by default | each user can turn it back on in *Window Manager Tweaks → Compositor* |
| `/etc/profile.d/jh7110-desktop.sh` | `GSK_RENDERER=cairo`, `WEBKIT_DISABLE_DMABUF_RENDERER=1`, `WEBKIT_DISABLE_COMPOSITING_MODE=1` | without them GNOME Web shows "Problem Displaying Page": its web process crashes in the CPU OpenGL fallback |
| `/etc/lightdm/lightdm.conf.d/50-jh7110.conf` and `/usr/local/bin/jh7110-display-setup` | LightDM with the GTK greeter and the XFCE session; sets the screen resolution before the login screen starts | see *Resolution* below |
| `/etc/wireplumber/main.lua.d/51-jh7110-outputs.lua` | names the two sound outputs *HDMI* and *Headphone jack*, and prefers HDMI as the default | both of the board's sound cards call themselves "Built-in Audio". A default picked in the volume control still wins |

With XFCE's defaults (compositing on, no shadow buffer) the desktop felt sluggish on the test
board; with the first two changes together it felt responsive.

It also sets `graphical.target` as the default boot target and enables LightDM, and records the
packages it added in `/var/lib/jh7110-desktop/installed-packages`.

## Resolution

The JH7110's HDMI output only supports a fixed list of pixel clocks, so many PC monitors' native
modes aren't offered (see the HDMI kernel project's notes). On the 3440×1440 test monitor, X picked
1152×864 by itself. So the login screen takes its resolution from the HDMI kernel's command line,
the same setting the text console uses:

```sh
echo video=HDMI-A-1:2560x1440@60 | sudo tee /boot/hdmi/cmdline   # or 1920x1080@60, ...
sudo update-grub
```

Then power-cycle. You can also change it per user in XFCE's *Settings → Display*.

## Going back

- Text console only, desktop kept installed: `sudo systemctl set-default multi-user.target`, then power-cycle
  (undo with `sudo systemctl set-default graphical.target`).
- To uninstall, log out of XFCE and run `sudo ./uninstall-desktop.sh` over SSH or from a text console.
  Review apt’s removal list before accepting. An empty, missing or invalid package record stops
  the script before it changes anything. This can happen if all the packages were already installed.

The installer saves the six system files it manages under `/var/lib/jh7110-desktop/original`
before installing packages. Repeat installs keep the first snapshot. After apt succeeds, uninstall
restores those originals and removes files that were absent. Save any later edits you want to keep.
Older installs have no snapshot, so unrecorded settings stay in place. Upgrading can only back up
what exists at upgrade time. Your home folder is left alone.

## Notes

- GNOME Web is the only full browser Ubuntu 24.04 packages for riscv64 (no Firefox or Chromium
  .debs). Its first start takes 30–45 seconds and heavy pages are slow without a GPU.
- After installing, Ubuntu's `needrestart` may print "Restarting the system to load the new kernel
  will not be handled automatically". It says that because it doesn't recognise the HDMI kernel; it
  can be ignored.
- The menu's *Mail Reader* entry has no mail program behind it. Thunderbird isn't packaged for
  riscv64; `claws-mail` and `evolution` are.
- Only basic fonts are installed, so Chinese, Japanese and Korean text shows as boxes. For those,
  `sudo apt-get install fonts-noto-cjk` (large).
- Use a power cycle rather than `reboot` on the VisionFive 2: a warm reset after Linux has used the
  SD card often fails in the boot ROM.

## License

GPL-2.0, like the HDMI kernel project.
