DESCRIPTION = "Deliberately broken bundle for the rollback test"
inherit bundle

RAUC_BUNDLE_COMPATIBLE = "${MACHINE}"
RAUC_BUNDLE_VERSION = "0.0.0-broken"
RAUC_BUNDLE_DESCRIPTION = "init exits on purpose"
RAUC_BUNDLE_FORMAT = "verity"
RAUC_BUNDLE_SLOTS = "rootfs"
RAUC_SLOT_rootfs = "bad-image"
RAUC_SLOT_rootfs[fstype] = "ext4"
