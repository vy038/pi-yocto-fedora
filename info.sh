#!/bin/bash
cd /workdir; set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; bitbake rauc-native -c addto_recipe_sysroot >/dev/null 2>&1
for b in /workdir/artifacts/v1/update-bundle-raspberrypi4-64.raucb /workdir/artifacts/v2/update-bundle-raspberrypi4-64.raucb /workdir/artifacts/bad-bundle-raspberrypi4-64.raucb; do
  echo "-- $b"; oe-run-native rauc-native rauc info --keyring=/workdir/keys/ca.cert.pem $b 2>&1 | grep -E "Verified|Version:|Compatible"; done
