#!/bin/bash
set -uo pipefail; cd /workdir
set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env >/dev/null; set -u
grep -q 'pi-v2' conf/local.conf || cat >> conf/local.conf <<'EOT'
hostname:pn-base-files = "pi-v2"
RAUC_BUNDLE_VERSION:pn-update-bundle = "1.1.0"
EOT
exec nice -n 19 ionice -c2 -n7 bitbake update-bundle
