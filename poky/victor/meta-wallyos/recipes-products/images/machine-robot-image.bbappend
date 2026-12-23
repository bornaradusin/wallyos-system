# WallyOS system additions
IMAGE_INSTALL += "wallyos-system nano"

# Release images (oskr/prod, or WALLY_SLIM=1 in the environment) leave the developer tools out.
# Dev images keep them. nano stays everywhere.
WALLY_DEV_TOOLS = "btop htop strace gdbserver vim-tiny"
IMAGE_INSTALL:remove = "${@d.getVar('WALLY_DEV_TOOLS') if d.getVar('WALLY_SLIM_BUILD') == '1' else ''}"

# The kernel is booted from the boot partition (boot.img). The 8 MB copy in /boot is never read.
ROOTFS_POSTPROCESS_COMMAND += " wallyos_drop_unused;"
wallyos_drop_unused () {
    rm -f ${IMAGE_ROOTFS}/boot/zImage*
    if [ "${WALLY_SLIM_BUILD}" = "1" ]; then
        # leftovers of the dev tools: btop's config (extra-conf) and the shell setup pointing at vim/btop
        rm -f ${IMAGE_ROOTFS}${sysconfdir}/btop.conf
        sed -i -e '/^alias btop=/d' -e "/^alias vi='vim'/d" -e 's/^EDITOR="vim"/EDITOR="nano"/' ${IMAGE_ROOTFS}${sysconfdir}/profile
    fi
}

ROOTFS_POSTPROCESS_COMMAND += " wallyos_check_rootfs;"
wallyos_check_rootfs () {
    # no shared private SSH host keys in the image: each robot makes its own on first boot
    if ls ${IMAGE_ROOTFS}${sysconfdir}/ssh/ssh_host_*_key > /dev/null 2>&1; then
        bbfatal "WallyOS: private SSH host keys found in the image"
    fi
    # the sshd config sshd really runs (SSHD_OPTS -f in /etc/default/ssh, set by OE's read-only rootfs
    # hook) must allow the root key login; both configs are checked, whichever ends up used
    cfg=$(sed -n "s/^SSHD_OPTS=.*-f *\([^' \"]*\).*/\1/p" ${IMAGE_ROOTFS}${sysconfdir}/default/ssh | tail -n 1)
    for c in $cfg ${sysconfdir}/ssh/sshd_config ${sysconfdir}/ssh/sshd_config_readonly; do
        f=${IMAGE_ROOTFS}$c
        [ -f $f ] || bbfatal "WallyOS: $c missing"
        grep -q '^AuthorizedKeysFile.*/etc/ssh/authorized_keys' $f || bbfatal "WallyOS: $c lacks /etc/ssh/authorized_keys"
        grep -q '^PubkeyAcceptedKeyTypes +ssh-rsa' $f || bbfatal "WallyOS: $c lacks PubkeyAcceptedKeyTypes +ssh-rsa"
        grep -q '^HostKey /data/ssh/' $f || bbfatal "WallyOS: $c has no HostKey in /data/ssh"
    done
    # the firewall units must wait for the xtables lock (they start together at boot)
    for u in iptables ip6tables; do
        f=$(ls ${IMAGE_ROOTFS}${systemd_unitdir}/system/$u.service ${IMAGE_ROOTFS}${nonarch_libdir}/systemd/system/$u.service 2> /dev/null | head -n 1)
        [ -n "$f" ] || bbfatal "WallyOS: $u.service not found"
        grep '^ExecStart=' $f | grep -q -- ' -w ' || bbfatal "WallyOS: $u.service ExecStart lacks -w"
    done
    [ -s ${IMAGE_ROOTFS}${sysconfdir}/ssh/authorized_keys ] || bbfatal "WallyOS: /etc/ssh/authorized_keys missing"

    if [ "${WALLY_SLIM_BUILD}" = "1" ]; then
        for f in btop htop strace gdbserver vim.tiny; do
            [ ! -e ${IMAGE_ROOTFS}${bindir}/$f ] || bbfatal "WallyOS: release image still has $f"
        done
        [ ! -e ${IMAGE_ROOTFS}${sysconfdir}/btop.conf ] || bbfatal "WallyOS: release image still has /etc/btop.conf"
        ! grep -q -E 'btop|vim' ${IMAGE_ROOTFS}${sysconfdir}/profile || bbfatal "WallyOS: /etc/profile still points at btop/vim"
        if find ${IMAGE_ROOTFS} -path ${IMAGE_ROOTFS}/anki -prune -o \( -name 'btop*' -o -name 'htop*' -o -name 'strace*' -o -name 'gdbserver*' -o -name 'vim*' -o -name 'libthread_db*' \) -print | grep -q .; then
            bbfatal "WallyOS: dev tool files left in the release image"
        fi
    fi
}
