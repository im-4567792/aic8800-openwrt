# Patch set

Fourteen patches applied, in order, to the AIC8800DC driver at the commit pinned
in `Makefile` (`For-ACGN/AIC8800DC`, `b4e4a491`). All fourteen apply cleanly
to that commit with no rejects.

Origins are stated per patch. Three states are used: **third-party** (taken from
a published package, credited in `THIRD_PARTY.md`), **origin not established**
(included because the build needs it, with no author identified), and
**this repository** (patch 014).

| patch | what it does | origin |
|---|---|---|
| 001-mark-intentional-switch-fallthrough | replaces a `// no break` comment with `fallthrough` so kernel 6.x compiles without a warning | third-party |
| 002-use-const-netdev-address | takes the device address as `const` where the newer API requires it | third-party |
| 003-annotate-variable-radiotap-buffer-copy | annotates a variable-length radiotap copy so the compiler's bounds analysis passes | third-party |
| 004-mark-ap-vlan-fallthrough | `fallthrough` annotation in the AP VLAN path | third-party |
| 005-mark-txq-ap-vlan-fallthrough | `fallthrough` annotation in the TXQ AP VLAN path | third-party |
| 006-update-main-for-linux-6.x | updates the main file for kernel 6.x APIs | third-party |
| 007-mark-tdls-default-fallthrough | `fallthrough` annotation in the TDLS default case | third-party |
| 008-validate-debugfs-mac-parse | validates the MAC address parsed from debugfs before use | third-party |
| 009-use-openwrt-firmware-path | points the firmware loader at the OpenWrt firmware directory | third-party |
| 010-build-against-openwrt-cfg80211-backport | adapts the driver to the cfg80211 in the OpenWrt backports | third-party |
| 011-add-cac-link-id-for-cfg80211-backport | adds the `link_id` argument to the CAC call for the backports API | third-party |
| 012-use-cfg80211-netdevice-registration | registers the netdevice through `cfg80211_register_netdevice` | third-party |
| 013-add-link-id-to-cfg80211-rx-frame-calls | adds the `link_id` argument to `cfg80211_rx_spurious_frame` and `cfg80211_rx_unexpected_4addr_frame`, following the upstream cfg80211 change in Linux commit 84b62b7 (6.17); without it the build fails against backports 6.18.55 | origin not established (the adaptation is upstream-driven; the same line exists in three public forks, all version guarded) |
| 014-avoid-self-referencing-sprintf | replaces a self-referencing `sprintf` with `strncat`, bounded; gcc 14 rejects the original | this repository (copyright (c) 2026 Ibrahim M; the same defect is fixed differently in radxa-pkg/aic8800 and Kiborgik/aic8800dc-linux-patched, and this form matches neither) |

`THIRD_PARTY.md` at the root of the repository carries the same information with
the license and repository for each source.
