# Troubleshooting

## At runtime

| symptom | what it means | what to do |
|---|---|---|
| `apk` refuses the package | the kernel version in the file name is not the running kernel | `uname -r`, rebuild against that kernel |
| device appears as `a69c:5722` | it enumerated in CD-ROM mode | switch it with a `usbmode` rule to `a69c:88de` |
| module loads, no `phy` appears | firmware missing | `ls /lib/firmware/aic8800DC/` |
| `radio0` down after boot, works after `wifi reload` | the USB device enumerated after netifd gave up | the retry service should handle it; `logread \| grep aic8800dc` |
| radio works, then stops | the USB bus number changed between boots | the retry service re-reads the sysfs path; check it is installed |
| `Invalid module format` | version magic mismatch | rebuild against the running kernel |
| 2.4 GHz works, 5 GHz missing | regulatory domain | set `option country` in `/etc/config/wireless` |
| no interface but `Wiphy` present | the radio is up, nothing is configured | add an interface, or configure `/etc/config/wireless` |

## While building

These are the failures that cost the most time on the first build, in the order
they appeared.

**The build compiles the whole distribution.** `CONFIG_ALL=y` was written into
`.config` by `make defconfig`, which selects every package in the tree. Delete the
three lines and the next `make` puts them back. Write
`# CONFIG_ALL is not set` into `.config` *before* `defconfig`, which is what
`scripts/build.sh` does; see `docs/build.md`.

**`wireless-regdb` fails with `No such file or directory` and `Error 127`.** The
SDK's `staging_dir/host/bin/python3` is a symlink to the machine that packaged the
SDK. Repoint the six dangling symlinks; `scripts/build.sh` does it, and
`docs/build.md` shows the loop.

**`Only garbage was found in the patch input`, naming a file in `patches/`.** A
non-patch file is in that directory. OpenWrt feeds every file there to `patch(1)`.
Keep notes outside `patches/`; the notes for this package are at `PATCHES.md`.

**`PKG_MIRROR_HASH` mismatch.** The upstream driver is not mirrored on
`sources.openwrt.org`, so the recorded hash does not match a fresh archive.
`PKG_MIRROR_HASH:=skip` in `Makefile` is what makes it fetch.

**`-Werror=missing-prototypes`, `-Werror=implicit-function-declaration`,
`-Werror=incompatible-pointer-types`.** The vendor code predates the kernel 6.12
defaults. The `KCFLAGS` line in `Makefile` downgrades those three to warnings. Do
not remove it.

**Compile errors around `cfg80211_...` arguments.** The patches in `patches/` are
what adapt the driver to the backports that ship with 25.12. If one is missing,
the compiler complains about the argument count. Apply the whole set, in order.

**Two `make` runs at once in one tree.** This corrupts the staging directory. The
symptom is an unrelated package failing to build, usually `libnl-tiny`. Never run
two builds in the same tree; use separate copies.

**ImageBuilder stops with a missing-image error.** A multi-line `PACKAGES=` value
breaks the quoting. Keep the list on one line.

## Checking a package before installing it

```sh
tar -tzf kmod-aic8800dc-*.apk | head
```

The kernel version in the file name is the one the modules were compiled against.
If it is not your `uname -r`, do not install it.
