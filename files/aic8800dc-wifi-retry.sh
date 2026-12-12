#!/bin/sh

radio_up() {
	ubus call network.wireless status 2>/dev/null |
		jsonfilter -e '@.radio0.up' 2>/dev/null
}

sync_radio_path() {
	local phy_path section iface iface_device

	phy_path="$(readlink -f /sys/class/ieee80211/phy0 2>/dev/null)"
	phy_path="${phy_path#/sys/devices/}"
	phy_path="${phy_path%/ieee80211/phy0}"
	[ -n "$phy_path" ] || return 1

	[ "$(uci -q get wireless.radio0.path)" = "$phy_path" ] && return 0

	logger -t aic8800dc "updating radio0 path to $phy_path"
	uci set wireless.radio0.path="$phy_path"

	# wifi config may create disabled radio sections when the USB bus number
	# changes. This board currently has one WLAN PHY, so retain the configured
	# radio0 and remove stale sections bound to previous enumerations.
	for iface in $(uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-iface$/\1/p'); do
		iface_device="$(uci -q get wireless."$iface".device)"
		[ "$iface_device" = "radio0" ] || uci -q delete wireless."$iface"
	done

	for section in $(uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-device$/\1/p'); do
		[ "$section" = "radio0" ] || uci -q delete wireless."$section"
	done

	uci commit wireless
	ubus call network reload >/dev/null 2>&1
	sleep 3
}

# usbmode and firmware loading can finish after netifd has exhausted its
# initial radio setup attempt. Give the normal boot path time to succeed,
# then retry only when an IEEE 802.11 PHY exists and radio0 is still down.
attempt=0
retries=0

while [ "$attempt" -lt 12 ]; do
	sleep 5
	attempt=$((attempt + 1))

	[ "$(radio_up)" = "true" ] && exit 0
	[ -e /sys/class/ieee80211/phy0 ] || continue
	sync_radio_path || continue

	retries=$((retries + 1))
	logger -t aic8800dc "phy0 ready but radio0 is down; retrying wireless setup ($retries/3)"
	wifi up radio0
	sleep 8

	if [ "$(radio_up)" = "true" ]; then
		logger -t aic8800dc "radio0 recovered after delayed PHY registration"
		exit 0
	fi

	[ "$retries" -ge 3 ] && break
done

logger -t aic8800dc "radio0 did not recover during the delayed startup window"
exit 1
