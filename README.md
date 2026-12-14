[![Watch the build](https://img.shields.io/badge/YouTube-Watch_the_build-FF0000?logo=youtube&logoColor=white)](https://youtu.be/DEUB627RTbk)

# AIC8800DC / AIC8800FC Wi-Fi 6 USB driver for OpenWrt 25.12

An OpenWrt package that builds the out-of-tree `aic8800dc` driver for the
AICSemi AIC8800DC / AIC8800FC USB adapter, with the fourteen patches needed to
compile it against kernel 6.12 and the mac80211 backports that ship with OpenWrt
25.12, and with the firmware installed where the driver looks for it.

OpenWrt does not drive this adapter out of the box. With this package it comes up
on 2.4 GHz and 5 GHz, in station, AP and monitor mode, on OpenWrt 25.12.6
x86/64 with kernel 6.12.112. It was tested on real hardware; `docs/verified.md`
has the evidence, command by command.

If you just bought the adapter and OpenWrt does not see it, this is the
repository you want. The source, the patches and the issue tracker are at
[github.com/im-4567792/aic8800-openwrt](https://github.com/im-4567792/aic8800-openwrt).

## The adapter

| item | value |
|---|---|
| USB ID | `a69c:88dc`, also enumerates as `a69c:8801`, `a69c:88dd`, `a69c:88de` |
| radio | AICSemi AIC8800DC / AIC8800FC, Wi-Fi 6, 2.4 + 5 GHz |
| sold as | UGREEN AX300 / CM760, and under other names |
| modules | `aic_load_fw`, `aic8800_fdrv` |
| firmware | `/lib/firmware/aic8800DC/` |
| driver | out-of-tree, GPL-3.0-only, fetched at build time (not stored here) |

On first plug-in the adapter often enumerates as a CD-ROM device (`a69c:5722`)
instead of a network adapter. That is the device, not the driver: switch it to
`a69c:88de` with a `usbmode` rule, or use the mode-switch tool the vendor ships.

## Quick start

You need OpenWrt 25.12.x on x86/64 with kernel **6.12.112**. Check first:

```sh
uname -r                   # must print 6.12.112
cat /etc/openwrt_release   # TARGET should be x86/64
ls /usr/bin/apk            # 25.12 and newer use apk, not opkg
```

Copy the package to `/tmp` on the router and install it:

```sh
apk add --allow-untrusted /tmp/kmod-aic8800dc-*.apk
reboot
```

The package carries the driver modules, the firmware and a small service that
recovers the radio when the USB device enumerates late at boot.

If your kernel is not 6.12.112, the package will not load: kernel modules are
tied to the exact kernel they were built against. Build one for your kernel with
the steps below - it needs no hardware.

On OpenWrt 24.10 and older the same recipe builds an `.ipk`; install it with
`opkg install --force-depends kmod-aic8800dc_*.ipk`.

## Check it worked

```sh
lsusb | grep -Ei 'a69c:88d'
lsmod | grep aic
dmesg | grep -i aic | tail
iw phy | grep -E '^Wiphy|Band [0-9]'
iw dev
```

You want a `Wiphy` with 2.4 and 5 GHz bands. `dmesg` should show
`aicwf_usb_chipmatch USE AIC8800DC` and the firmware loading from
`/lib/firmware/aic8800DC/`.

## Bring it up as an access point

```sh
iw phy phy0 interface add wlan-ap type __ap
printf 'interface=wlan-ap\ndriver=nl80211\nssid=test-ap\nhw_mode=g\nchannel=6\n' > /tmp/ap.conf
hostapd -B /tmp/ap.conf && sleep 2 && iw dev
logread | grep -i 'AP-ENABLED'
```

For a permanent AP, configure `/etc/config/wireless` and set a WPA2 or WPA3 key.
Do not leave an open AP running.

## Read this before you build

Four things cost hours on the first build here. They are not this repository's
inventions; three of them are properties of the official SDK, and one was a bug
in this repository that is now fixed.

**1. The SDK turns on `CONFIG_ALL` by itself.** An SDK's `Config.in` gives `ALL`
a default of `y`, so the first `make defconfig` writes `CONFIG_ALL=y`,
`CONFIG_ALL_KMODS=y` and `CONFIG_ALL_NONSHARED=y` into `.config` and selects
every package in the tree: 1,923 packages for 25.12.6, when you asked for one.
Deleting those three lines *after* `defconfig` does not work - the next `make`
regenerates the config and puts them back, which is why the first attempts here
built for half an hour and produced nothing. The fix is to write
`# CONFIG_ALL is not set` into `.config` **before** the first `defconfig`;
`defconfig` keeps a value it finds and only fills in what is missing. That takes
the selection down to 1,314. `scripts/build.sh` does this.

**2. Six symlinks in the official SDK dangle.** The SDK this was built against is
the official one from `downloads.openwrt.org`: its sha256 matches the published
`sha256sums` and its usign signature verifies against the OpenWrt keyring. Inside
it, exactly six symlinks under `staging_dir/host/bin` point at the machine that
packaged the SDK:

| link | points at |
|---|---|
| `python`, `python3` | `/opt/venv/bin/python3.9` |
| `gcc` | `/builder/openwrt-25_12_x86_64/ccache_cc.sh` |
| `g++` | `/builder/openwrt-25_12_x86_64/ccache_cxx.sh` |
| `xxd` | `/builder/shared-workdir/build/scripts/xxdi.pl` |
| `ldconfig` | `/builder/shared-workdir/build/scripts/noop.sh` |

That is how OpenWrt packages the SDK. Nothing here added or patched them, and no
other entry in that directory is affected: the rest of the absolute paths there
(`/bin/bash`, `/bin/grep`, `/usr/bin/file`) are ordinary system paths that
resolve on any Linux. The first of the six to run is host `python3`, and the
build then dies in `wireless-regdb` - a dependency of `wifi-scripts`, which
`kmod-mac80211` needs - with:

```
staging_dir/host/bin/python3: No such file or directory
make[2]: *** [...wireless-regdb.../.built] Error 127
```

The error names `wireless-regdb`, but nothing is wrong with it.
`scripts/build.sh` repoints every dangling symlink under `staging_dir/host/bin`
at the local tool of the same name (`ldconfig` goes to the SDK's own
`scripts/noop.sh`) and says so in its output.

**3. A note file inside `patches/` is applied as a patch.** OpenWrt feeds every
file in a package's `patches/` directory to `patch(1)`, in name order. The patch
notes for this package used to live at `patches/README.md`, so a build applied
the fourteen real patches cleanly and then died with `Only garbage was found in
the patch input`. The notes now live at `PATCHES.md`, outside `patches/`, and
`patches/` holds exactly the fourteen `.patch` files. If you add notes, keep them
out of that directory.

**4. Check the SDK before you trust it.** The build downloads a 1.4 GB toolchain
and compiles kernel modules with it. Verify the tarball first:

```sh
curl -fsSLO https://downloads.openwrt.org/releases/25.12.6/targets/x86/64/sha256sums
sha256sum openwrt-sdk-25.12.6-*.tar.zst    # must match the line in sha256sums
```

For 25.12.6 x86/64 the expected value is
`1864152619092e781fa36a401960c8e9ae42d6a364c44ee5f0b197ca5f3c0fcc`. The release
directory also carries `sha256sums.sig`, a usign (ed25519) signature over that
file, verifiable with the OpenWrt keyring key `b5043e70f9a75cde`
(<https://github.com/openwrt/keyring>).

## Build it yourself

Use the SDK for the exact release you run. The driver compiles against the
mac80211 backports that ship with that release (backports 6.18.55 in 25.12.6),
which is why the patch set is version specific.

SDK downloads for every release and target:
<https://downloads.openwrt.org/releases/>. For 25.12.6 on x86/64:

```sh
wget https://downloads.openwrt.org/releases/25.12.6/targets/x86/64/openwrt-sdk-25.12.6-x86-64_gcc-14.3.0_musl.Linux-x86_64.tar.zst
mkdir -p /path/to/sdk
tar --zstd -xf openwrt-sdk-25.12.6-*.tar.zst -C /path/to/sdk --strip-components=1
SDK_DIR=/path/to/sdk ./scripts/build.sh
```

The script installs the SDK's base feed, repairs the six dangling symlinks, turns
`CONFIG_ALL` off, copies this package into the SDK tree, selects it, builds it
and copies the resulting package into `./out`. `docs/build.md` walks the same
steps by hand, including the ImageBuilder route and the 24.10 variant.

Two rules that cost hours if you break them:

* Never run two `make` jobs in the same OpenWrt tree. It corrupts the staging
  directory and the failure surfaces in an unrelated package.
* Keep the `KCFLAGS` line in `Makefile`. The vendor code trips kernel 6.12's
  `-Werror` defaults, and the build then dies on warnings that are not your bug.

### How long the build takes

A clean build from a freshly extracted SDK, on a machine with **one core**,
took **17 minutes 20 seconds** (1,040 seconds). Most of that is the kernel and the mac80211
backports, which have to be built once per SDK tree; on a laptop or desktop with
more cores it is faster. A second run in the same tree only rebuilds the package
and takes a minute or two, because the script skips `defconfig` when `.config` is
already correct.

The same build was also recorded on video for a walkthrough. That session took
**25 minutes 41 seconds** on the same one-core machine, and the difference is the
recorder: rendering and encoding frames competed with the build for that single
core. The 17 minutes 20 seconds above is the clean measurement, with nothing else
running.

## If something does not work

| symptom | cause | fix |
|---|---|---|
| `apk` refuses the package | kernel mismatch | rebuild against your kernel (`uname -r`) |
| device shows as `a69c:5722` | it enumerated as a CD-ROM | switch it to `a69c:88de` with a `usbmode` rule |
| driver loads, no `phy` | firmware missing | `ls /lib/firmware/aic8800DC/` |
| radio down after boot, fine after `wifi reload` | USB enumerated late | the retry service should handle it; `logread \| grep aic8800dc` |
| `Invalid module format` | version magic mismatch | rebuild for your kernel |
| 2.4 GHz only, no 5 GHz | regulatory domain | set `option country` in `/etc/config/wireless` |
| AIC radio works, then stops | USB bus number changed between boots | the retry service re-reads the sysfs path; check it is installed |

More in `docs/troubleshooting.md`, including the build failures that cost the
most time here.

## What was verified on real hardware

| item | value |
|---|---|
| OpenWrt | 25.12.6 `r33311-981c978eff` |
| kernel | 6.12.112 |
| target | `x86/64`, generic, ext4-combined |
| toolchain | musl, gcc 14.3.0 |
| package format | `apk` v3 |
| built package | `kmod-aic8800dc-6.12.112.2025.03.03-r7.apk`, 347,968 bytes |

The adapter was passed through from the host to the router VM as a USB device:
firmware loaded, the radio scanned neighbouring networks, and `hostapd` reached
`AP-ENABLED` on 2.4 GHz and 5 GHz. `docs/verified.md` keeps the evidence.

## Compatibility

| must match | this build | how to check |
|---|---|---|
| package format | `apk` (25.12+) | `ls /usr/bin/apk /bin/opkg` |
| target | `x86/64` | `grep TARGET /etc/openwrt_release` |
| kernel | 6.12.112 | `uname -r` |
| release | 25.12.6 | `cat /etc/openwrt_release` |

Same release and kernel: install the package directly. Different 25.12.x kernel:
rebuild with that SDK. 24.10 or older: rebuild, you get `.ipk`. Another
architecture: rebuild for that target.

## License and credits

Everything here is GPL-3.0 (see `LICENSE`), except the driver and the firmware,
which are not stored in this repository: the package downloads the driver from
its upstream repository at a pinned commit and installs the firmware it carries.

The OpenWrt package recipe and its first twelve patches came from someone else's
published work. Patch 013 has no established author and is marked that way.
Patch 014 was written for this repository. `THIRD_PARTY.md` lists every outside
source, one entry per source, each marked as upstream, third-party, work of this
repository, or origin not established; `PATCHES.md` lists the fourteen patches
with what each one does and where it came from. `NOTICE` states what the
copyright here covers and what it does not.

Not affiliated with AICSemi, UGREEN or the OpenWrt project. Adapter names are
used only to say what works.
