# Wrapper: reuse netui's own OpenWrt Makefile unchanged against the prebuilt dist/.
# build.sh exports NETUI_SRC (and NETUI_VERSION = tag without "v") and, in the
# generated feed copy, links files/ and agent/ next to this Makefile because
# the upstream Makefile references them relative to its own directory.
ifndef NETUI_SRC
$(error NETUI_SRC not set; run via build.sh)
endif
NETUI_DIST := $(NETUI_SRC)/dist
NETUI_VERSION ?= 0.7.0
include $(NETUI_SRC)/openwrt/Makefile
