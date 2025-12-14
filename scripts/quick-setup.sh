#!/bin/sh
# NSA325v2 NFS Quick Setup
# Run this script as root on the NAS after:
# 1. Booting from FFP USB
# 2. Installing Entware-ng, Dropbear, MetaRepository via web interface

echo "============================================"
echo "  NSA325v2 NFS Server Quick Setup"
echo "============================================"
echo ""

# Check if running as root
if [ "$(id -u)" != "0" ]; then
    echo "ERROR: This script must be run as root"
    exit 1
fi

# Find RAID
RAID_PATH=$(ls -d /i-data/*/ 2>/dev/null | head -1 | sed 's/\/$//')
if [ -z "$RAID_PATH" ]; then
    echo "ERROR: RAID not mounted at /i-data/"
    exit 1
fi
echo "RAID found at: $RAID_PATH"

# Check Entware
if [ ! -x /opt/bin/opkg ]; then
    echo ""
    echo "ERROR: Entware not found!"
    echo ""
    echo "Please complete these steps first:"
    echo "1. Configure repository:"
    echo "   echo 'http://mijzelf.duckdns.org/zyxel/zypkg-repo/' > ${RAID_PATH}/admin/zy-pkgs/web_prefix"
    echo ""
    echo "2. Open web interface and install:"
    echo "   - MetaRepository"
    echo "   - Entware-ng"
    echo "   - Dropbear"
    echo ""
    echo "3. Enable all packages in web interface"
    echo "4. Re-run this script"
    exit 1
fi

echo "Entware found at /opt"
echo ""

# Get network config
NETWORK="192.168.10.0/24"
echo "Default network: $NETWORK"
echo "Press Enter to accept, or type new network:"
read USER_NET
[ -n "$USER_NET" ] && NETWORK="$USER_NET"

echo ""
echo "=== Installing NFS packages ==="
/opt/bin/opkg update
/opt/bin/opkg install nfs-kernel-server
/opt/bin/opkg install nfs-kernel-server-utils

echo ""
echo "=== Configuring NFS ==="

# Create directories
mkdir -p /opt/var/lib/nfs
touch /opt/var/lib/nfs/etab
touch /opt/var/lib/nfs/rmtab
touch /opt/var/lib/nfs/xtab

# Create exports
echo "${RAID_PATH} ${NETWORK}(rw,sync,no_subtree_check,no_root_squash)" > /opt/etc/exports
echo "Exports configured:"
cat /opt/etc/exports

# Create init script
cat > /opt/etc/init.d/S56nfs << 'EOF'
#!/bin/sh
NFS_DIR="/opt/var/lib/nfs"

start() {
    echo "Starting NFS server..."
    mkdir -p $NFS_DIR
    touch $NFS_DIR/etab $NFS_DIR/rmtab $NFS_DIR/xtab
    pidof portmap > /dev/null || /opt/sbin/portmap
    sleep 1
    /opt/sbin/rpc.nfsd 8
    /opt/sbin/rpc.mountd
    /opt/sbin/exportfs -a
    /opt/sbin/exportfs -v
}

stop() {
    killall rpc.mountd rpc.nfsd 2>/dev/null
    /opt/sbin/exportfs -ua
}

case "$1" in
    start) start ;;
    stop) stop ;;
    restart) stop; sleep 2; start ;;
    *) echo "Usage: $0 {start|stop|restart}" ;;
esac
EOF

chmod +x /opt/etc/init.d/S56nfs

echo ""
echo "=== Starting NFS ==="
/opt/etc/init.d/S56nfs start

echo ""
echo "=== Verifying ==="
ps | grep -E "nfsd|mountd|portmap" | grep -v grep

NAS_IP=$(ifconfig eth0 2>/dev/null | grep 'inet addr' | awk -F: '{print $2}' | awk '{print $1}')
[ -z "$NAS_IP" ] && NAS_IP="<NAS_IP>"

echo ""
echo "============================================"
echo "  Setup Complete!"
echo "============================================"
echo ""
echo "Mount command for Linux clients:"
echo "  sudo mount -t nfs -o vers=3 ${NAS_IP}:${RAID_PATH} /mnt/nsa325"
echo ""
echo "Next steps:"
echo "  1. Remove FFP USB stick"
echo "  2. Reboot: sync && reboot"
echo "  3. SSH back in and verify NFS auto-started"
echo ""
