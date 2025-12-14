#!/bin/sh
# NSA325v2 - Step 1: Configure Package Repository
# Run this script as root on the NAS after booting from FFP USB

echo "=== NSA325v2 Package Repository Setup ==="

# Find RAID mount point
RAID_PATH=$(ls -d /i-data/*/ 2>/dev/null | head -1)

if [ -z "$RAID_PATH" ]; then
    echo "ERROR: RAID not mounted. Check /i-data/"
    exit 1
fi

echo "Found RAID at: $RAID_PATH"

# Create zy-pkgs directory if needed
mkdir -p "${RAID_PATH}admin/zy-pkgs"

# Create web_prefix file
REPO_URL="http://mijzelf.duckdns.org/zyxel/zypkg-repo/"
echo "$REPO_URL" > "${RAID_PATH}admin/zy-pkgs/web_prefix"

echo "Repository configured: $REPO_URL"
echo ""
echo "=== Next Steps ==="
echo "1. Open web interface: http://<NAS_IP>"
echo "2. Go to System Setting -> Firmware/Packages"
echo "3. Click 'Retrieve List From Internet'"
echo "4. Install: MetaRepository, Entware-ng, Dropbear"
echo "5. Enable all installed packages"
echo "6. Then run: ./02-install-nfs.sh"
