#!/usr/bin/env bash
# Copyright (c) 2026 Ibrahim M
#
# Build the AIC8800DC kernel package for OpenWrt from an SDK or a source tree.
#
#   SDK_DIR=/path/to/openwrt-sdk ./scripts/build.sh [-j N]
#   ./scripts/build.sh /path/to/openwrt-sdk
#
# The tree must match the target and kernel you run: kernel modules are
# kernel-version specific, which is why the kernel version ends up in the file
# name of the package.
set -euo pipefail

JOBS="$(nproc)"
SDK="${SDK_DIR:-}"

while [ $# -gt 0 ]; do
	case "$1" in
		-j) JOBS="$2"; shift 2 ;;
		-j*) JOBS="${1#-j}"; shift ;;
		-h|--help) sed -n '2,10p' "$0"; exit 0 ;;
		*) SDK="$1"; shift ;;
	esac
done

if [ -z "$SDK" ]; then
	echo "error: point me at an OpenWrt source tree or SDK" >&2
	echo "       SDK_DIR=/path/to/sdk $0   or   $0 /path/to/sdk" >&2
	exit 2
fi
[ -f "$SDK/Makefile" ] || { echo "error: $SDK is not an OpenWrt tree (no Makefile)" >&2; exit 2; }

# The SDK ships its feeds uninstalled: package/ holds only the base tree, so
# kmod-mac80211 and kmod-cfg80211 do not exist as packages yet, and a package
# that depends on them cannot build. Install the base feed first.
if [ ! -d "$SDK/package/feeds/base" ]; then
	echo "==> installing the base feed (the SDK ships it uninstalled)"
	( cd "$SDK" && ./scripts/feeds update base && ./scripts/feeds install -a ) || {
		echo "error: installing the feeds failed; run it by hand in $SDK:" >&2
		echo "       ./scripts/feeds update base && ./scripts/feeds install -a" >&2
		exit 2
	}
fi

# The official 25.12 SDK ships a few staging_dir/host/bin entries as absolute
# symlinks into the machine that built the SDK (/builder/..., /opt/venv/...).
# They are broken everywhere else, and the first one that runs - host python3,
# from wireless-regdb - fails the build with "No such file or directory" and
# Error 127. Repoint the broken ones at the tools this machine does have.
for link in "$SDK"/staging_dir/host/bin/*; do
	[ -L "$link" ] && [ ! -e "$link" ] || continue
	name="${link##*/}"
	case "$name" in
		python|python3) target="$(command -v python3 || true)" ;;
		gcc)            target="$(command -v gcc || true)" ;;
		g++)            target="$(command -v g++ || true)" ;;
		ldconfig)       target="$SDK/scripts/noop.sh" ;;
		*)              target="$(command -v "$name" || true)" ;;
	esac
	if [ -n "$target" ] && [ -e "$target" ]; then
		ln -sfn "$target" "$link"
		echo "==> repointed $link -> $target (the SDK points it at its own build machine)"
	fi
done

REPO="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$SDK/package/kernel/aic8800dc"

echo "==> tree: $SDK"
echo "==> installing the package into $DEST"
rm -rf "$DEST"
mkdir -p "$DEST"
tar -C "$REPO" -cf - --exclude='*.apk' --exclude='*.ipk' Makefile files patches | tar -C "$DEST" -xf -

CONFIG_BLOCK='
CONFIG_PACKAGE_kmod-mac80211=m
CONFIG_PACKAGE_kmod-cfg80211=m
CONFIG_PACKAGE_kmod-usb-core=m
CONFIG_PACKAGE_kmod-aic8800dc=m
'

# An SDK defaults CONFIG_ALL to y, which selects every package in the tree:
# "build one package" then becomes a multi-hour build of the whole universe.
# Turn it off before defconfig runs. defconfig keeps the value it finds, so the
# switch has to be written as "# CONFIG_ALL is not set" and has to be in .config
# before the first defconfig, not after it.
CHANGED=0
if [ -f "$SDK/.config" ]; then
	if grep -qE '^CONFIG_ALL(_KMODS|_NONSHARED)?=y$' "$SDK/.config"; then
		echo "==> turning CONFIG_ALL off in $SDK/.config (the SDK selects everything by default)"
		sed -i -e 's/^CONFIG_ALL=y$/# CONFIG_ALL is not set/' \
			-e 's/^CONFIG_ALL_KMODS=y$/# CONFIG_ALL_KMODS is not set/' \
			-e 's/^CONFIG_ALL_NONSHARED=y$/# CONFIG_ALL_NONSHARED is not set/' "$SDK/.config"
		CHANGED=1
	fi
else
	echo "==> creating $SDK/.config with CONFIG_ALL off (the SDK selects everything by default)"
	printf '%s\n' \
		'# CONFIG_ALL is not set' \
		'# CONFIG_ALL_KMODS is not set' \
		'# CONFIG_ALL_NONSHARED is not set' > "$SDK/.config"
	CHANGED=1
fi

if ! grep -q '^CONFIG_PACKAGE_kmod-aic8800dc=m' "$SDK/.config"; then
	echo "$CONFIG_BLOCK" >> "$SDK/.config"
	echo "==> added the driver config to $SDK/.config"
	CHANGED=1
fi

# Only generate the config when this run changed it. defconfig rewrites .config,
# which makes every package look stale and rebuilds the kernel and the whole
# mac80211 backports tree; running it on an unchanged .config turns a re-run into
# a second full build.
if [ "$CHANGED" = 1 ]; then
	echo "==> make defconfig"
	make -C "$SDK" defconfig >/dev/null

	# defconfig drops symbols it considers unselectable; put ours back if so
	while read -r line; do
		[ -z "$line" ] && continue
		sym="${line%%=*}"
		grep -q "^${sym}=" "$SDK/.config" || echo "$line" >> "$SDK/.config"
	done <<< "$CONFIG_BLOCK"
else
	echo "==> .config already has the driver config and CONFIG_ALL off, skipping defconfig"
fi

echo "==> building kmod-aic8800dc with -j$JOBS"
make -C "$SDK" package/kernel/aic8800dc/compile V=s -j"$JOBS"

OUT="$REPO/out"
mkdir -p "$OUT"
find "$SDK/bin" -name 'kmod-aic8800dc-*' -exec cp -v {} "$OUT"/ \; 2>/dev/null || true

echo
echo "==> packages in $OUT"
ls -1 "$OUT" 2>/dev/null || echo "   (nothing copied - check the build log above)"
