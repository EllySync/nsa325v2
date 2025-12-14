#!/bin/sh
# NSA325v2 - Step 2: Install NFS Server
# Run this script as root on the NAS after installing Entware-ng

echo "=== NSA325v2 NFS Server Installation ==="

# Check if opkg is available
if [ ! -x /opt/bin/opkg ]; then
    echo "ERROR: Entware not installed. Install via web interface first."
    echo "Go to System Setting -> Firmware/Packages -> Install Entware-ng"
    exit 1
fi

# Update package list
echo "Updating package list..."
/opt/bin/opkg update

# Install NFS packages
echo "Installing nfs-kernel-server..."
/opt/bin/opkg install nfs-kernel-server

echo "Installing nfs-kernel-server-utils..."
/opt/bin/opkg install nfs-kernel-server-utils

echo ""
echo "=== NFS packages installed ==="
echo "Next run: ./03-setup-nfs.sh"
