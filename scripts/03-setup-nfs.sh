#!/bin/sh
# NSA325v2 - Step 3: Configure and Start NFS Server
# Run this script as root on the NAS

echo "=== NSA325v2 NFS Configuration ==="

# Find RAID mount point
RAID_PATH=$(ls -d /i-data/*/ 2>/dev/null | head -1 | sed 's/\/$//')

if [ -z "$RAID_PATH" ]; then
    echo "ERROR: RAID not mounted. Check /i-data/"
    exit 1
fi

echo "Found RAID at: $RAID_PATH"

# Default network - change if needed
NETWORK="192.168.10.0/24"

echo ""
echo "Current network setting: $NETWORK"
echo "Press Enter to use this, or type a different network (e.g., 192.168.1.0/24):"
read USER_NETWORK

if [ -n "$USER_NETWORK" ]; then
    NETWORK="$USER_NETWORK"
fi

echo "Using network: $NETWORK"

# Create NFS directories
echo "Creating NFS directories..."
mkdir -p /opt/var/lib/nfs
touch /opt/var/lib/nfs/etab
touch /opt/var/lib/nfs/rmtab
touch /opt/var/lib/nfs/xtab

# Create exports file
echo "Creating exports file..."
echo "${RAID_PATH} ${NETWORK}(rw,sync,no_subtree_check,no_root_squash)" > /opt/etc/exports
echo "Export configured:"
cat /opt/etc/exports

# Create NFS init script
echo "Creating NFS init script..."
cat > /opt/etc/init.d/S56nfs << 'ENDSCRIPT'
#!/bin/sh
# NFS Server init script for NSA325v2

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
ENDSCRIPT

chmod +x /opt/etc/init.d/S56nfs

# Start NFS
echo ""
echo "Starting NFS server..."
/opt/etc/init.d/S56nfs start

# Verify
echo ""
echo "=== Verification ==="
echo "NFS processes:"
ps | grep -E "nfsd|mountd|portmap" | grep -v grep

echo ""
echo "=== Setup Complete ==="
echo ""
echo "To mount from a Linux client:"
echo "  sudo mount -t nfs -o vers=3 <NAS_IP>:${RAID_PATH} /mnt/nsa325"
echo ""
echo "Next steps:"
echo "1. Remove FFP USB stick"
echo "2. Reboot: sync && reboot"
echo "3. Verify NFS auto-starts after reboot"
