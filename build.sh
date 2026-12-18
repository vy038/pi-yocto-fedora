#!/bin/bash
# Runs INSIDE the crops/poky container (cwd /workdir). Idempotent: safe to re-run after a stop.
set -euo pipefail
cd /workdir
[ -d bitbake ] || git clone -b 2.18 https://git.openembedded.org/bitbake
if [ ! -d bitbake-builds/rauc-raspberrypi5/build ]; then
  ./bitbake/bin/bitbake-setup init --non-interactive \
    https://raw.githubusercontent.com/rauc/meta-rauc-community/wrynose/meta-rauc-raspberrypi/bitbake-setup/rauc-raspberrypi.conf.json \
    rauc-raspberrypi5
fi
set +u; . bitbake-builds/rauc-raspberrypi5/build/init-build-env; set -u
if ! bitbake-getvar --value MACHINE | grep -qx raspberrypi4-64; then
  bitbake-config-build enable-fragment machine/raspberrypi4-64
  bitbake-config-build list-fragments | grep -q 'machine/raspberrypi5.*enabled' &&
    bitbake-config-build disable-fragment machine/raspberrypi5 || true
fi
grep -q '# ---- my additions ----' conf/local.conf || cat >> conf/local.conf <<'EOF'

# ---- my additions ----
INHERIT += "rm_work"
EXTRA_IMAGE_FEATURES += "ssh-server-dropbear"
CMDLINE_DEBUG = "panic=5"
MYKEYS = "${@os.path.abspath(d.getVar('TOPDIR') + '/../../../keys')}"
RAUC_KEYRING_FILE = "${MYKEYS}/ca.cert.pem"
RAUC_CERT_FILE    = "${MYKEYS}/dev-1.cert.pem"
RAUC_KEY_FILE     = "${MYKEYS}/private/dev-1.key.pem"
# Keep the host usable: ~2 GB RAM per thread, and stop cleanly before the disk fills
BB_NUMBER_THREADS = "3"
PARALLEL_MAKE = "-j 3"
BB_DISKMON_DIRS = "STOPTASKS,${TMPDIR},5G,100K STOPTASKS,${DL_DIR},2G,100K STOPTASKS,${SSTATE_DIR},2G,100K HALT,${TMPDIR},1G,100K"
EOF
echo "MACHINE=$(bitbake-getvar --value MACHINE)  KEYRING=$(bitbake-getvar --value RAUC_KEYRING_FILE)"
[ -n "${SETUP_ONLY:-}" ] && exit 0
exec nice -n 19 ionice -c2 -n7 bitbake core-image-base update-bundle
