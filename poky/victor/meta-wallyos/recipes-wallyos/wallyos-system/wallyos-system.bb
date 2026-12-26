SUMMARY = "WallyOS system settings: small RAM journal, zram swap, crash dump cleanup, logd after leprop"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = " \
    file://10-wallyos.conf \
    file://wally-zram \
    file://wally-zram.service \
    file://wallyos-crashdumps.conf \
    file://logd-after-leprop.conf \
    file://leprop-socket-dir.conf \
"
S = "${UNPACKDIR}"

inherit systemd allarch
SYSTEMD_SERVICE:${PN} = "wally-zram.service"
SYSTEMD_AUTO_ENABLE = "enable"
RDEPENDS:${PN} = "util-linux-mkswap util-linux-swapon"

do_install() {
    install -D -m 0644 ${S}/10-wallyos.conf ${D}${sysconfdir}/systemd/journald.conf.d/10-wallyos.conf
    install -D -m 0755 ${S}/wally-zram ${D}${sbindir}/wally-zram
    install -D -m 0644 ${S}/wally-zram.service ${D}${systemd_system_unitdir}/wally-zram.service
    install -D -m 0644 ${S}/logd-after-leprop.conf ${D}${systemd_system_unitdir}/logd.service.d/10-wallyos-leprop.conf
    install -D -m 0644 ${S}/leprop-socket-dir.conf ${D}${systemd_system_unitdir}/leprop.service.d/10-wallyos-socketdir.conf
    install -D -m 0644 ${S}/wallyos-crashdumps.conf ${D}${nonarch_libdir}/tmpfiles.d/wallyos-crashdumps.conf
}

FILES:${PN} += "${systemd_system_unitdir} ${nonarch_libdir}/tmpfiles.d"
