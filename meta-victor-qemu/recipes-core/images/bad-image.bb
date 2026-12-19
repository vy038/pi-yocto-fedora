SUMMARY = "Deliberately broken QEMU rootfs: /sbin/init exits so the kernel panics"
require recipes-core/images/core-image-minimal.bb

# Same additions as meta-rauc-qemuarm's core-image-minimal.bbappend (that file only matches the exact recipe name)
IMAGE_INSTALL:append = " u-boot-fw-utils u-boot-default-env kernel-image devicetree-qemuarm rauc e2fsprogs-mke2fs mtd-utils"
IMAGE_FSTYPES = "tar.bz2 wic.qcow2"
IMAGE_BOOT_FILES = "boot.scr"
WKS_FILE:qemuarm64 = "rauc-qemuarm.wks"
do_image_wic[depends] += "u-boot:do_deploy"

ROOTFS_POSTPROCESS_COMMAND += "break_init;"
break_init() {
    rm -f ${IMAGE_ROOTFS}/sbin/init
    printf '#!/bin/sh\necho "bad-image: init exiting on purpose"\nexit 1\n' > ${IMAGE_ROOTFS}/sbin/init
    chmod 0755 ${IMAGE_ROOTFS}/sbin/init
}
