#!/bin/bash
cd /workdir; set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; bitbake rauc-native -c addto_recipe_sysroot >/dev/null 2>&1
E=/workdir/evil-keys; Q=/workdir/artifacts/qemu
oe-run-native rauc-native rauc resign --no-verify --signing-keyring=$E/ca.cert.pem --cert=$E/dev-1.cert.pem --key=$E/private/dev-1.key.pem $Q/update-bundle-qemuarm64.raucb $Q/evil-qemu.raucb 2>&1 | tail -1
for b in update-bundle-qemuarm64 evil-qemu bad-bundle-qemuarm64; do echo "-- $b"; oe-run-native rauc-native rauc info --keyring=/workdir/keys/ca.cert.pem $Q/$b.raucb 2>&1 | grep -E "Verified|Compatible|Version|failed"; done
