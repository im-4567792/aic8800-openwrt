# What was verified, and how

Everything below was observed on real hardware, on OpenWrt 25.12.6
(`r33311-981c978eff`), kernel 6.12.112, target x86/64 generic ext4-combined,
musl, gcc 14.3.0. The router was a VM on a hypervisor with the adapter passed
through to it, which is the same path a bare-metal install takes once the device
is on the bus.

## The adapter

| item | value |
|---|---|
| model | AICSemi AIC8800DC (AIC8800FC reported by the same driver) |
| USB ID | `a69c:88dc` |
| modules | `aic_load_fw`, `aic8800_fdrv` |
| radio | 2.4 + 5 GHz, 802.11ax |
| built package | `kmod-aic8800dc-6.12.112.2025.03.03-r7.apk`, 347,968 bytes |

## Enumeration

```sh
lsusb
```

The adapter appeared as `a69c:88dc`. On a first plug-in it can enumerate as a
CD-ROM device (`a69c:5722`) until it is switched, which is what the `usbmode` note
in the README is about.

## Driver load and firmware

```sh
lsmod | grep aic
dmesg | grep -i aic | tail
```

The driver reported `aicwf_usb_chipmatch USE AIC8800DC` and loaded its firmware
from `/lib/firmware/aic8800DC/`.

## Radio and scan

```sh
iw phy | grep -E '^Wiphy|Band [0-9]'
iw dev wlan0 scan | grep -E 'SSID|signal'
```

One Wiphy with a 2.4 GHz and a 5 GHz band, and neighbouring networks visible with
signal levels.

## Access point mode

```sh
iw phy phy0 interface add wlan-ap type __ap
hostapd -B /tmp/ap.conf
logread | grep -i 'AP-ENABLED'
```

`hostapd` reached `AP-ENABLED` on 2.4 GHz and on 5 GHz, and a client associated
and passed traffic.

## Default state after install

The wireless configuration ships with the radio disabled. Nothing turns an open
access point on by itself: enabling a radio is a deliberate step, and it should be
done with a WPA2 or WPA3 key.

## What is not claimed

* No long-term soak test. The verification is functional: load, scan, associate,
  serve as an AP.
* No throughput benchmark is published here, because it depends on the host, the
  USB controller and the channel, not on the driver package.
* Only x86/64 was built here. The recipe is target-independent, but an ARM or
  MIPS build has not been run in this repository.
