include $(TOPDIR)/rules.mk

PKG_NAME:=aic8800dc
PKG_VERSION:=2025.03.03
PKG_RELEASE:=7

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/For-ACGN/AIC8800DC.git
PKG_SOURCE_VERSION:=b4e4a49137f08eab403770d323274fd95514c830
PKG_MIRROR_HASH:=skip

PKG_MAINTAINER:=LubanCat 2 OpenWrt community
PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE

STAMP_CONFIGURED_DEPENDS := $(STAGING_DIR)/usr/include/mac80211-backport/backport/autoconf.h

include $(INCLUDE_DIR)/kernel.mk
include $(INCLUDE_DIR)/package.mk

define KernelPackage/aic8800dc
  SUBMENU:=Wireless Drivers
  TITLE:=AIC8800DC/FC USB Wi-Fi driver
  DEPENDS:=@USB_SUPPORT +@DRIVER_11AX_SUPPORT +kmod-cfg80211 +kmod-mac80211 +kmod-usb-core
  FILES:= \
	$(PKG_BUILD_DIR)/drivers/aic8800/aic_load_fw/aic_load_fw.ko \
	$(PKG_BUILD_DIR)/drivers/aic8800/aic8800_fdrv/aic8800_fdrv.ko
  AUTOLOAD:=$(call AutoLoad,50,aic_load_fw aic8800_fdrv)
endef

define KernelPackage/aic8800dc/description
  Experimental out-of-tree driver for AICSemi AIC8800DC/FC USB Wi-Fi
  adapters, including the Ugreen AX300 USB device a69c:88de.
endef

NOSTDINC_FLAGS := \
	$(KERNEL_NOSTDINC_FLAGS) \
	-I$(PKG_BUILD_DIR)/drivers/aic8800 \
	-I$(STAGING_DIR)/usr/include/mac80211-backport \
	-I$(STAGING_DIR)/usr/include/mac80211-backport/uapi \
	-I$(STAGING_DIR)/usr/include/mac80211 \
	-I$(STAGING_DIR)/usr/include/mac80211/uapi \
	-include backport/backport.h

define Build/Compile
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		$(KERNEL_MAKE_FLAGS) \
		M="$(PKG_BUILD_DIR)/drivers/aic8800" \
		KBUILD_EXTRA_SYMBOLS="$(LINUX_DIR)/../symvers/mac80211.symvers" \
		NOSTDINC_FLAGS="$(NOSTDINC_FLAGS)" \
		CONFIG_PLATFORM_UBUNTU=n \
		KCFLAGS="-Wno-error=missing-prototypes -Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types" \
		modules
endef

define KernelPackage/aic8800dc/install
	$(INSTALL_DIR) $(1)/lib/firmware/aic8800DC
	$(CP) $(PKG_BUILD_DIR)/fw/aic8800DC/* $(1)/lib/firmware/aic8800DC/
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/aic8800dc-wifi-retry.init $(1)/etc/init.d/aic8800dc-wifi-retry
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) ./files/aic8800dc-wifi-retry.sh $(1)/usr/sbin/aic8800dc-wifi-retry
endef

$(eval $(call KernelPackage,aic8800dc))
