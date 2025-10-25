# DisplayLink Driver Installation for CachyOS/Arch Linux

This directory contains scripts to manage DisplayLink drivers on your CachyOS/Arch Linux system.

## Files

- **install-displaylink.sh** - Installation script for DisplayLink drivers
- **uninstall-displaylink.sh** - Uninstallation script to remove DisplayLink drivers
- **DISPLAYLINK-README.md** - This documentation file

## Installation

### Prerequisites

- CachyOS or Arch Linux system
- `yay` AUR helper installed
- Sudo privileges

### Installation Steps

1. Make sure the script is executable:
   ```bash
   chmod +x install-displaylink.sh
   ```

2. Run the installation script:
   ```bash
   ./install-displaylink.sh
   ```

3. Follow the on-screen prompts

### What the Installation Script Does

1. Checks for required dependencies (kernel headers, DKMS, yay)
2. Removes old EVDI packages if present
3. Installs `evdi-dkms` (version 1.14.11 or newer)
4. Installs `displaylink` driver (version 6.2 or newer)
5. Builds EVDI kernel module for your current kernel
6. Loads the EVDI kernel module
7. Enables and starts the DisplayLink service
8. Displays installation status and useful information

## Uninstallation

### Uninstallation Steps

1. Make sure the script is executable:
   ```bash
   chmod +x uninstall-displaylink.sh
   ```

2. Run the uninstallation script:
   ```bash
   ./uninstall-displaylink.sh
   ```

3. Follow the on-screen prompts

### What the Uninstallation Script Does

1. Stops and disables DisplayLink service
2. Unloads EVDI kernel module
3. Removes DisplayLink and EVDI packages
4. Cleans up DKMS modules
5. Removes leftover files
6. Displays removal status

## Usage

### After Installation

Once installed, simply plug in your DisplayLink device (USB dock, adapter, etc.) and it should be automatically detected. Configure your displays using your desktop environment's display settings.

### Useful Commands

```bash
# Check DisplayLink service status
systemctl status displaylink.service

# Restart DisplayLink service
sudo systemctl restart displaylink.service

# View DisplayLink logs in real-time
journalctl -u displaylink.service -f

# Check if EVDI module is loaded
lsmod | grep evdi

# Check DKMS status
dkms status evdi

# Manually load EVDI module
sudo modprobe evdi

# Manually unload EVDI module
sudo rmmod evdi
```

## Troubleshooting

### Service Won't Start

1. Check if EVDI module is loaded:
   ```bash
   lsmod | grep evdi
   ```

2. If not loaded, try loading it manually:
   ```bash
   sudo modprobe evdi
   ```

3. Check service logs:
   ```bash
   journalctl -u displaylink.service -n 50
   ```

### Display Not Detected

1. Restart the DisplayLink service:
   ```bash
   sudo systemctl restart displaylink.service
   ```

2. Unplug and replug your DisplayLink device

3. Check system logs:
   ```bash
   dmesg | grep -i displaylink
   dmesg | grep -i evdi
   ```

### After Kernel Update

The EVDI module should be automatically rebuilt by DKMS when you update your kernel. If you experience issues after a kernel update:

1. Check DKMS status:
   ```bash
   dkms status evdi
   ```

2. If the module is not built for your current kernel, rebuild it:
   ```bash
   sudo dkms install evdi/$(pacman -Qi evdi-dkms | grep Version | awk '{print $3}' | cut -d'-' -f1) -k $(uname -r)
   ```

3. Reload the module:
   ```bash
   sudo modprobe evdi
   sudo systemctl restart displaylink.service
   ```

### Module Build Fails

If DKMS fails to build the module, ensure you have the correct kernel headers:

```bash
# For CachyOS kernel
sudo pacman -S linux-cachyos-headers

# For LTS kernel
sudo pacman -S linux-cachyos-lts-headers
```

Then try rebuilding:
```bash
sudo dkms remove evdi/1.14.11 --all
sudo dkms install evdi/1.14.11 -k $(uname -r)
```

## Technical Details

### Installed Packages

- **evdi-dkms**: Dynamic Kernel Module Support version of EVDI
  - Provides the kernel module for DisplayLink functionality
  - Automatically rebuilds on kernel updates
  - Version: 1.14.11 or newer

- **displaylink**: DisplayLink user-space driver
  - Manages DisplayLink devices
  - Provides the DisplayLink Manager service
  - Version: 6.2 or newer

### System Integration

- **Kernel Module**: `/usr/lib/modules/$(uname -r)/kernel/drivers/gpu/drm/evdi/evdi.ko.zst`
- **Service File**: `/usr/lib/systemd/system/displaylink.service`
- **Service Enabled**: Auto-starts on boot (graphical.target)
- **DKMS Source**: `/usr/src/evdi-1.14.11/`

## Compatibility

- **OS**: CachyOS, Arch Linux, Manjaro, EndeavourOS (and other Arch-based distributions)
- **Kernel**: Linux 5.10+ (tested with 6.12+ and 6.17+)
- **DisplayLink Devices**: DL-6xxx, DL-5xxx, DL-41xx, DL-3xxx series

## Known Issues

- **Multiple monitor limitations**: DisplayLink has performance limitations compared to native GPU outputs
- **DRM/HDCP content**: Some DRM-protected content may not display on DisplayLink monitors
- **Gaming performance**: Not recommended for gaming due to latency

## Support

For issues specific to:
- **DisplayLink driver**: Check [DisplayLink AUR page](https://aur.archlinux.org/packages/displaylink)
- **EVDI module**: Check [EVDI GitHub](https://github.com/DisplayLink/evdi)
- **CachyOS**: Visit [CachyOS Forum](https://discuss.cachyos.org/)

## License

These scripts are provided as-is for managing DisplayLink drivers on Arch-based systems.

## Version History

- **v1.0** (2025-10-26): Initial release
  - Installation script with full error checking
  - Uninstallation script with cleanup
  - Comprehensive documentation

---

**Last Updated**: October 26, 2025
**Author**: Auto-generated for CachyOS system
