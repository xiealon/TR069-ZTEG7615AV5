#!/bin/sh
# Copy the four TR-069 packages into an ImmortalWrt/OpenWrt source tree.
# Usage: ./install-into-openwrt.sh /path/to/immortalwrt
set -e
if [ -z "$1" ] || [ ! -d "$1/package" ]; then
	echo "usage: $0 /path/to/immortalwrt" >&2
	exit 1
fi
here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
dst="$1/package/zte"
mkdir -p "$dst"
for p in easycwmp libmicroxml luci-app-easycwmp luci-app-zte-tr069; do
	echo "installing $p -> $dst/$p"
	cp -a "$here/package/zte/$p" "$dst/$p"
done
cat >&2 <<'EOF'
Copied. Now enable in .config:
  CONFIG_PACKAGE_libmicroxml=y
  CONFIG_PACKAGE_easycwmp=y
  CONFIG_PACKAGE_luci-app-easycwmp=y
  CONFIG_PACKAGE_luci-app-zte-tr069=y
Then run: make defconfig && make -j$(nproc)
EOF