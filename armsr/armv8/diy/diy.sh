#!/bin/bash
set -e

# Remove old packages
rm -rf feeds/luci/applications/luci-app-dae feeds/luci/applications/luci-app-passwall feeds/packages/net/dae

# Clone new packages
git clone https://github.com/daeuniverse/openwrt-packages --single-branch --depth=1 clone/daepkg
DAE_TAG="v$(sed -n 's/^PKG_VERSION:=//p' clone/daepkg/dae/Makefile | sed 's/.*,//; s/)$//')"
git clone --recurse-submodules --depth=1 --branch "$DAE_TAG" https://github.com/daeuniverse/dae clone/daepkg/dae/src
git clone https://github.com/Openwrt-Passwall/openwrt-passwall --depth=1 clone/passwall
git clone https://github.com/ophub/luci-app-amlogic --single-branch --depth=1 clone/amlogic
git clone https://github.com/Zerogiven-OpenWRT-Packages/luci-app-podman --single-branch --depth=1 feeds/luci/applications/luci-app-podman

# Adjust source code
awk '{ print } index($0, "$(LN) ../v2ray/geosite.dat") { print "\t$(INSTALL_DIR) $(1)/lib/upgrade/keep.d"; print "\techo /etc/dae > $(1)/lib/upgrade/keep.d/dae" }' clone/daepkg/dae/Makefile > clone/daepkg/dae/Makefile.new && mv clone/daepkg/dae/Makefile.new clone/daepkg/dae/Makefile
grep -q 'keep.d/dae' clone/daepkg/dae/Makefile || { echo 'diy: failed to add keep.d install line to dae Makefile'; exit 1; }
sed -i 's|^PKG_BUILD_DIR:=|PKG_BUILD_DEPENDS:=golang1.27/host\nPKG_BUILD_DIR:=|' clone/daepkg/dae/Makefile
grep -q 'PKG_BUILD_DEPENDS:=golang1.27/host' clone/daepkg/dae/Makefile || { echo 'diy: failed to inject golang build dep into dae Makefile'; exit 1; }
sed -i 's/--set=llvm.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/' feeds/packages/lang/rust/Makefile

# Adjust packages
cp -rf clone/amlogic/luci-app-amlogic clone/daepkg/luci-app-dae clone/passwall/luci-app-passwall feeds/luci/applications/
cp -rf clone/daepkg/dae clone/daepkg/vmlinux-btf-builtin feeds/packages/net/
cp -rf clone/daepkg/luci-lib-daeuniverse feeds/luci/libs/

# Clean packages
rm -rf clone
