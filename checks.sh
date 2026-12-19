#!/bin/bash
# Runs inside the container. Host-side verification checks 1-3 (+ later ones).
set -uo pipefail; cd /workdir
set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; set -u
bitbake rauc-native -c addto_recipe_sysroot >/dev/null 2>&1
D=tmp/deploy/images/raspberrypi4-64; K=/workdir/keys; E=/workdir/evil-keys
rauc() { oe-run-native rauc-native rauc "$@"; }
echo "== 1. signed by my CA"; rauc info --keyring=$K/ca.cert.pem $D/update-bundle-raspberrypi4-64.raucb 2>&1 | grep -E "Compatible|Version|Verified|signature"
echo "== 2. evil CA bundle rejected"
rauc resign --keyring=$K/ca.cert.pem --signing-keyring=$E/ca.cert.pem --cert=$E/dev-1.cert.pem --key=$E/private/dev-1.key.pem $D/update-bundle-raspberrypi4-64.raucb /workdir/artifacts/evil.raucb 2>&1 | tail -2
rauc info --keyring=$K/ca.cert.pem /workdir/artifacts/evil.raucb 2>&1 | tail -2
echo "== 3. tampered bundle rejected"
cp $D/update-bundle-raspberrypi4-64.raucb /tmp/t.raucb; S=$(stat -c %s /tmp/t.raucb)
printf '\x00' | dd of=/tmp/t.raucb bs=1 seek=$((S-500)) conv=notrunc 2>/dev/null
rauc info --keyring=$K/ca.cert.pem /tmp/t.raucb 2>&1 | tail -2
