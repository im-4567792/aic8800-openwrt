# Third-party sources

Everything in this repository comes from one of four places, and each entry
below says which:

* **Upstream** - downloaded at build time, not stored here.
* **Third-party** - someone else's published work, included or adapted here.
* **This repository** - written or changed here.
* **Origin not established** - included because the build needs it, with no
  author identified. Nothing is claimed for it.

## AIC8800DC driver and firmware

* State: **Upstream**
* Repository: <https://github.com/For-ACGN/AIC8800DC>
* Commit: `b4e4a49137f08eab403770d323274fd95514c830` (2025-03-03)
* License declared by upstream: GPL-3.0-only
* Used by: `Makefile`, as `PKG_SOURCE_URL` and `PKG_SOURCE_VERSION`

The package downloads this source at build time. No driver source and no AIC
firmware are stored in this repository.

## OpenWrt package recipe, retry service and patches 001-012

* State: **Third-party**
* Repository: <https://github.com/kasonhaimen/openwrt-aic8800dc>
* License: GPL-3.0
* Taken: `Makefile` (the package definition), `files/aic8800dc-wifi-retry.init`,
  `files/aic8800dc-wifi-retry.sh`, and `patches/001` through `012`

Changed here in the Makefile, and only here:

* `PKG_MIRROR_HASH:=skip`, because the upstream repository is not mirrored on
  `sources.openwrt.org` and the recorded hash does not match a fresh archive.
* an added `KCFLAGS` line, `-Wno-error=missing-prototypes
  -Wno-error=implicit-function-declaration
  -Wno-error=incompatible-pointer-types`, because the vendor code trips kernel
  6.12's `-Werror` defaults.

Everything else in those files is unchanged from the source above. The patches
001-012 are byte-identical to the ones published there.

## Patch 013

* State: **Origin not established** (the file itself)
* File: `patches/013-add-link-id-to-cfg80211-rx-frame-calls.patch`

It adapts the driver to an upstream cfg80211 change. The `link_id` argument was
added to `cfg80211_rx_spurious_frame()` and `cfg80211_rx_unexpected_4addr_frame()`
by Linux commit `84b62b72b4c759b51568e44b0e8dc80f4cb8a2b9`, "wifi:
cfg80211/mac80211: report link ID for unexpected frames", Michael-CY Lee
<michael-cy.lee@mediatek.com>, 2025-07-21, first released in 6.17. Without the
patch those two calls pass too few arguments and the driver does not compile
against backports 6.18.55.

The same adaptation appears in `radxa-pkg/aic8800`
(`debian/patches/fix-linux-6.17-build.patch`, introduced by Jianfeng Liu on
2025-09-30), in `Kiborgik/aic8800dc-linux-patched` and in `juerware/aic8800dc`,
all behind version guards. This copy is the unguarded form used for a
single-kernel backports build. Because the edit is forced by the new signature,
matching text elsewhere is not evidence of copying, and it is not evidence of
authorship either.

## Patch 014

* State: **This repository** - written here, copyright (c) 2026 Ibrahim M.
* File: `patches/014-avoid-self-referencing-sprintf.patch`

It replaces `sprintf(aic_fw_path, "%s/%s", aic_fw_path, "aic8800DC")`, which
writes into its own source buffer: undefined behaviour, and gcc 14 rejects it.
The replacement appends with `strncat`, bounded by `sizeof` minus the current
length minus one.

Independent work, not a copy. The same defect is fixed two other ways in public:
`radxa-pkg/aic8800` uses `strlcat` and applies it to different files
(`aicwf_compat_8800d80.c`, `aicwf_compat_8800d80x2.c`, `rwnx_platform.c`, patch by
Mecid Urganci, 2026-10-09), and `Kiborgik/aic8800dc-linux-patched` uses a bounds
check plus plain `strcat` in this same file. This implementation matches neither,
and upstream `For-ACGN/AIC8800DC` never fixed the defect at all.

## OpenWrt SDK and toolchain

* State: **Upstream**, build input only
* Source: <https://downloads.openwrt.org/releases/>
* Not redistributed here. The CI downloads the SDK for the target release.

## License text

* State: **Third-party**
* `LICENSE` - GNU General Public License version 3, Free Software Foundation
