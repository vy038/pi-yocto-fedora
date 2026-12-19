#!/bin/bash
# Inside the container. Separate build dir (qemuarm and Pi layers bbappend the same RAUC recipes).
set -uo pipefail; cd /workdir
LAY=/workdir/bitbake-builds/rauc-raspberrypi5/layers
B=/workdir/build-qemu
if [ ! -d $B/conf ]; then
  set +u; . $LAY/openembedded-core/oe-init-build-env $B >/dev/null; set -u
  bitbake-layers add-layer $LAY/meta-rauc $LAY/meta-rauc-community/meta-rauc-qemuarm /workdir/meta-victor-qemu 2>&1 | tail -3
  cat >> conf/local.conf <<'EOT'

# ---- qemu additions (from meta-rauc-qemuarm kas-qemuarm.yml) ----
MACHINE = "qemuarm64"
PREFERRED_PROVIDER_virtual/bootloader = "u-boot"
QB_DEFAULT_BIOS:qemuarm64 = "u-boot.bin"
QB_ROOTFS_OPT:qemuarm64 = "-drive id=disk0,file=@ROOTFS@,if=none,format=qcow2 -device virtio-blk-device,drive=disk0"
QB_OPT_APPEND:qemuarm64 += " -drive if=pflash,format=raw,index=1,file=${TMPDIR}/deploy/images/${MACHINE}/bootenv.img"
QB_MEM:qemuarm64 = "-m 3G"
DISTRO_FEATURES:append = " rauc"
INIT_MANAGER = "systemd"
PREFERRED_RPROVIDER_u-boot-default-env = "libubootenv"
EXTRA_IMAGE_FEATURES += "allow-empty-password allow-root-login empty-root-password ssh-server-openssh"
DL_DIR = "/workdir/bitbake-builds/.bitbake-setup-downloads"
SSTATE_DIR = "/workdir/bitbake-builds/.sstate-cache"
INHERIT += "rm_work"
RAUC_KEYRING_FILE = "/workdir/keys/ca.cert.pem"
RAUC_CERT_FILE = "/workdir/keys/dev-1.cert.pem"
RAUC_KEY_FILE = "/workdir/keys/private/dev-1.key.pem"
BB_NUMBER_THREADS = "3"
PARALLEL_MAKE = "-j 3"
BB_DISKMON_DIRS = "STOPTASKS,${TMPDIR},5G,100K STOPTASKS,${DL_DIR},2G,100K STOPTASKS,${SSTATE_DIR},2G,100K HALT,${TMPDIR},1G,100K"
EOT
else
  set +u; . $LAY/openembedded-core/oe-init-build-env $B >/dev/null; set -u
fi
echo "MACHINE=$(bitbake-getvar --value MACHINE) DISTRO=$(bitbake-getvar --value DISTRO)"
[ -n "${SETUP_ONLY:-}" ] && exit 0
exec nice -n 19 ionice -c2 -n7 bitbake core-image-minimal update-bundle bad-bundle
