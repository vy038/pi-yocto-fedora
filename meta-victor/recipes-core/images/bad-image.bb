SUMMARY = "Deliberately broken rootfs: /sbin/init exits so the kernel panics"
require recipes-core/images/core-image-base.bb
require recipes-core/images/rauc-kernel-in-rootfs.inc

ROOTFS_POSTPROCESS_COMMAND += "break_init;"
break_init() {
    rm -f ${IMAGE_ROOTFS}/sbin/init
    printf '#!/bin/sh\necho "bad-image: init exiting on purpose"\nexit 1\n' > ${IMAGE_ROOTFS}/sbin/init
    chmod 0755 ${IMAGE_ROOTFS}/sbin/init
}
