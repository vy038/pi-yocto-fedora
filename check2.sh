#!/bin/bash
set -uo pipefail; cd /workdir
set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; set -u
D=tmp/deploy/images/raspberrypi4-64; K=/workdir/keys; E=/workdir/evil-keys
rauc() { oe-run-native rauc-native rauc "$@"; }
rauc resign --no-verify --signing-keyring=$E/ca.cert.pem --cert=$E/dev-1.cert.pem --key=$E/private/dev-1.key.pem $D/update-bundle-raspberrypi4-64.raucb /workdir/artifacts/evil.raucb 2>&1 | tail -2
echo "-- info against MY keyring:"; rauc info --keyring=$K/ca.cert.pem /workdir/artifacts/evil.raucb 2>&1 | tail -2
echo "-- info against EVIL keyring (sanity, should pass):"; rauc info --keyring=$E/ca.cert.pem /workdir/artifacts/evil.raucb 2>&1 | grep Verified
