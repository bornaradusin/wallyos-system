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
    # No host keys in /etc/ssh makes OE's read-only rootfs hook run sshd with sshd_config_readonly.
    # Keep that file the same as sshd_config (root key in /etc/ssh/authorized_keys, +ssh-rsa).
    install -m 0600 ${D}${sysconfdir}/ssh/sshd_config ${D}${sysconfdir}/ssh/sshd_config_readonly
    install -m 0644 ${UNPACKDIR}/wally-sshdgenkeys.service ${D}${systemd_system_unitdir}/sshdgenkeys.service
    sed -i -e 's,@LIBEXECDIR@,${libexecdir}/${BPN},g' ${D}${systemd_system_unitdir}/sshdgenkeys.service
}
