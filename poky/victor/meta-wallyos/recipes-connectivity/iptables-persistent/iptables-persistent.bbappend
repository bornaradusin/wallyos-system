# WallyOS: iptables.service and ip6tables.service start at the same moment early in boot and both take
# /run/xtables.lock; without -w the loser fails at once ("Can't lock /run/xtables.lock") and its
# rules are never loaded. -w waits for the lock.
do_install:append() {
    sed -i -E 's,^(Exec(Start|Reload)=/usr/sbin/iptables-restore) ,\1 -w ,' ${D}${systemd_unitdir}/system/iptables.service
    grep -q '^ExecStart=/usr/sbin/iptables-restore -w ' ${D}${systemd_unitdir}/system/iptables.service || bbfatal "iptables.service: ExecStart not changed"
}
