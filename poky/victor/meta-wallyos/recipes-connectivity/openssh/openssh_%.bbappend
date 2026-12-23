# WallyOS: SSH host keys are made on each robot's first boot and kept on /data/ssh.
# WireOS ships the same private host keys in every image (meta-qcom); they are removed here.
# Login with /etc/ssh/authorized_keys (the robot's root key) is unchanged.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://wally-sshdgenkeys.service"

OPENSSH_HOST_KEY_DIR = "/data/ssh"

do_install:append() {
    rm -f ${D}${sysconfdir}/ssh/ssh_host_*
    for f in sshd_config sshd_config_readonly; do
        [ -f ${D}${sysconfdir}/ssh/$f ] || continue
        sed -i '/^HostKey /d' ${D}${sysconfdir}/ssh/$f
        for t in ed25519 ecdsa rsa; do
            echo "HostKey ${OPENSSH_HOST_KEY_DIR}/ssh_host_${t}_key" >> ${D}${sysconfdir}/ssh/$f
        done
    done
    install -m 0644 ${UNPACKDIR}/wally-sshdgenkeys.service ${D}${systemd_system_unitdir}/sshdgenkeys.service
    sed -i -e 's,@LIBEXECDIR@,${libexecdir}/${BPN},g' ${D}${systemd_system_unitdir}/sshdgenkeys.service
}
