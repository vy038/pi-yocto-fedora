do_configure:append () {
    sed -i 's|^setenv bootargs_default ""|setenv bootargs_default "console=ttyAMA0 panic=5"|' "${UNPACKDIR}/boot.cmd"
    grep -q 'panic=5' "${UNPACKDIR}/boot.cmd" || bbfatal "panic=5 not injected into boot.cmd"
}
