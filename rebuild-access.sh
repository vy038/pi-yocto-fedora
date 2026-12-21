#!/bin/bash
# Inside the container: rebuild v1 + bad + v2 with WiFi and password/key SSH (no empty-password login).
set -euo pipefail; cd /workdir
set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; set -u
D=tmp/deploy/images/raspberrypi4-64; A=/workdir/artifacts
bitbake-config-build list-fragments 2>/dev/null | grep -q 'root-login-with-empty-password' && \
  bitbake-config-build disable-fragment core/yocto/root-login-with-empty-password || true
sed -i '/^hostname:pn-base-files = "pi-v2"$/d; /^RAUC_BUNDLE_VERSION:pn-update-bundle = "1.1.0"$/d' conf/local.conf
grep -q '# ---- access ----' conf/local.conf || cat >> conf/local.conf <<'EOT'
# ---- access ----
# WiFi + SSH with password or key; empty-password login removed (fragment disabled)
EXTRA_IMAGE_FEATURES += "allow-root-login"
IMAGE_INSTALL:append = " victor-access"
IMAGE_CLASSES += "extrausers"
EXTRA_USERS_PARAMS = "usermod -p '${@open('/workdir/secrets/root-pw.hash').read().strip().replace('$', chr(92) + '$')}' root;"
EOT
echo "FRAGMENTS: $(grep OE_FRAGMENTS conf/toolcfg.conf)"
echo "FEATURES: $(bitbake-getvar --value EXTRA_IMAGE_FEATURES)  HOST: $(bitbake-getvar --value hostname -r base-files)"
nice -n 19 ionice -c2 -n7 bitbake core-image-base update-bundle bad-bundle
mkdir -p $A/v1 && cp -L $D/core-image-base-raspberrypi4-64.rootfs.{wic.bz2,wic.bmap,ext4} $D/update-bundle-raspberrypi4-64.raucb $A/v1/
cp -L $D/bad-bundle-raspberrypi4-64.raucb $A/
cat >> conf/local.conf <<'EOT'
hostname:pn-base-files = "pi-v2"
RAUC_BUNDLE_VERSION:pn-update-bundle = "1.1.0"
EOT
nice -n 19 ionice -c2 -n7 bitbake update-bundle
mkdir -p $A/v2 && cp -L $D/update-bundle-raspberrypi4-64.raucb $D/core-image-base-raspberrypi4-64.rootfs.ext4 $A/v2/
echo REBUILD-OK
