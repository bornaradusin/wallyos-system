# WallyOS: iptables.service and ip6tables.service start at the same moment early in boot and both take
# /run/xtables.lock; without -w the loser fails at once ("Can't lock /run/xtables.lock") and its
# rules are never loaded. "-w 5" waits up to 5 s for the lock. This iptables-restore (1.8, legacy)
# needs the seconds as a separate argument: a bare -w takes the rules file as the seconds and fails.
do_install:append() {
    sed -i -E 's,^(Exec(Start|Reload)=/usr/sbin/ip6tables-restore) ,\1 -w 5 ,' ${D}${systemd_unitdir}/system/ip6tables.service
    grep -q '^ExecStart=/usr/sbin/ip6tables-restore -w 5 ' ${D}${systemd_unitdir}/system/ip6tables.service || bbfatal "ip6tables.service: ExecStart not changed"
}
