SUMMARY = "WiFi client config (wlan0, DHCP) and root SSH key for the dev Pi"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"
# ponytail: secrets come from /workdir/secrets (outside the layer), never committed
FILESEXTRAPATHS:prepend := "/workdir/secrets:"
SRC_URI = "file://wifi.conf file://authorized_keys"
RDEPENDS:${PN} = "wpa-supplicant"
inherit allarch

do_install() {
    install -d ${D}${sysconfdir}/wpa_supplicant
    { echo "ctrl_interface=/var/run/wpa_supplicant"; grep -v '^\s*#psk=' ${UNPACKDIR}/wifi.conf; } \
        > ${D}${sysconfdir}/wpa_supplicant/wpa_supplicant-wlan0.conf
    chmod 0600 ${D}${sysconfdir}/wpa_supplicant/wpa_supplicant-wlan0.conf

    install -d ${D}${sysconfdir}/systemd/network
    printf '[Match]\nName=wlan0\n\n[Network]\nDHCP=yes\n\n[DHCPv4]\nClientIdentifier=mac\n' > ${D}${sysconfdir}/systemd/network/25-wlan.network

    install -d ${D}${sysconfdir}/systemd/system/multi-user.target.wants
    ln -sf ${systemd_system_unitdir}/wpa_supplicant@.service \
        ${D}${sysconfdir}/systemd/system/multi-user.target.wants/wpa_supplicant@wlan0.service

    install -d -m 0700 ${D}${ROOT_HOME}/.ssh
    install -m 0600 ${UNPACKDIR}/authorized_keys ${D}${ROOT_HOME}/.ssh/authorized_keys
}
FILES:${PN} += "${ROOT_HOME}/.ssh"
