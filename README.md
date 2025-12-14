# NSA325v2 NFS Server Setup Guide

This guide documents how to enable NFS server on a ZyXEL NSA325v2 NAS running stock firmware V4.81(AALS.1).

## Prerequisites

- NSA325v2 with stock firmware V4.81(AALS.1)
- FFP (Fonz Fun Plug) USB stick for initial root access
- Network access to the NAS

## Overview

The setup process:
1. Boot from FFP USB to get root access
2. Configure Mijzelf's package repository
3. Install MetaRepository, Entware-ng, and Dropbear via web interface
4. Install NFS server via opkg
5. Configure NFS exports and init scripts
6. Reboot - NFS auto-starts without USB

## Step 1: Prepare FFP USB Stick

If you already have an FFP USB stick, skip to Step 2.

### Download FFP Package
```bash
# MD5: a92a84af378ac0c12ee43ab880fc5c12
wget http://mijzelf.duckdns.org/zyxel/zypkg-repo/ffp_0.7_arm_004.zpkg

# Verify checksum
echo "a92a84af378ac0c12ee43ab880fc5c12  ffp_0.7_arm_004.zpkg" | md5sum -c -
```

## Step 2: Boot from FFP USB

1. Plug FFP USB into **back USB port** (not front USB3)
2. Power on or reboot the NAS
3. Wait 2-3 minutes for boot
4. SSH in: `ssh root@<NAS_IP>` (IP may change when booting from USB)

## Step 3: Configure Package Repository

Once logged in via SSH as root:

```bash
# Find the RAID mount point
RAID_PATH=$(ls -d /i-data/*/ | head -1)

# Create web_prefix file with Mijzelf's repository
echo "http://mijzelf.duckdns.org/zyxel/zypkg-repo/" > ${RAID_PATH}admin/zy-pkgs/web_prefix

# Verify
cat ${RAID_PATH}admin/zy-pkgs/web_prefix
```

Or run the provided script:
```bash
./scripts/01-setup-repo.sh
```

## Step 4: Install Packages via Web Interface

1. Open web interface: `http://<NAS_IP>`
2. Go to **System Setting** → **Firmware/Packages**
3. Click **Retrieve List From Internet**
4. Install these packages (select each and click Install/Upgrade):
   - **MetaRepository**
   - **Entware-ng**
   - **Dropbear**
5. After installation, **Enable** each package

## Step 5: Install NFS Server

SSH back into the NAS and run:

```bash
# Update Entware package list
/opt/bin/opkg update

# Install NFS server
/opt/bin/opkg install nfs-kernel-server
/opt/bin/opkg install nfs-kernel-server-utils
```

Or run the provided script:
```bash
./scripts/02-install-nfs.sh
```

## Step 6: Configure NFS

```bash
# Find RAID path
RAID_PATH=$(ls -d /i-data/*/ | head -1 | sed 's/\/$//')

# Create exports file
echo "${RAID_PATH} 192.168.10.0/24(rw,sync,no_subtree_check,no_root_squash)" > /opt/etc/exports

# Create NFS directories
mkdir -p /opt/var/lib/nfs
touch /opt/var/lib/nfs/etab
touch /opt/var/lib/nfs/rmtab
touch /opt/var/lib/nfs/xtab

# Copy the init script
cp scripts/S56nfs /opt/etc/init.d/S56nfs
chmod +x /opt/etc/init.d/S56nfs

# Start NFS
/opt/etc/init.d/S56nfs start

# Verify
ps | grep -E "nfsd|mountd|portmap"
```

Or run the provided script:
```bash
./scripts/03-setup-nfs.sh
```

## Step 7: Remove USB and Reboot

1. Remove the FFP USB stick
2. Reboot: `sync && reboot`
3. Wait 2-3 minutes
4. SSH in: `ssh root@<NAS_IP>`
5. Verify NFS is running: `ps | grep -E "nfsd|mountd|portmap"`

## Step 8: Test NFS Mount

From a Linux client:

```bash
# Install NFS client
sudo apt install nfs-common

# Create mount point
sudo mkdir -p /mnt/nsa325

# Mount (replace IP and path)
sudo mount -t nfs -o vers=3 192.168.10.135:/i-data/c2a6d4f8 /mnt/nsa325

# Verify
df -h /mnt/nsa325
ls /mnt/nsa325
```

## Persistent Mount (fstab)

Add to `/etc/fstab` on the client:

```
192.168.10.135:/i-data/c2a6d4f8  /mnt/nsa325  nfs  vers=3,defaults,_netdev  0  0
```

## Troubleshooting

### NFS services not running after reboot
- Check if Entware-ng is **Enabled** in web interface
- Manually start: `/opt/etc/init.d/S56nfs start`

### "Stale file handle" error
```bash
# On NAS, restart NFS
killall rpc.mountd rpc.nfsd portmap 2>/dev/null
/opt/etc/init.d/S56nfs start
```

### "Protocol not supported" error
- Use NFSv3: `mount -t nfs -o vers=3 ...`

### SSH connection refused
- Ensure Dropbear is installed and **Enabled** in web interface

## Network Info

| Device | IP (example) |
|--------|--------------|
| NAS (stock firmware) | 192.168.10.35 |
| NAS (FFP USB boot) | 192.168.10.135 |

Note: IP may differ when booting from USB vs stock firmware.

## Files Reference

| File | Purpose |
|------|---------|
| `/opt/etc/exports` | NFS export configuration |
| `/opt/etc/init.d/S56nfs` | NFS startup script |
| `/opt/etc/init.d/S55portmap` | Portmap startup script |
| `/opt/var/lib/nfs/` | NFS state files |

## Credits

- **Mijzelf** - Package repository and Entware-ng packages
- **Fonz** - Original Fun Plug
- **ZyXEL Community** - Documentation and support
