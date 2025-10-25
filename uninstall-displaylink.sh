#!/bin/bash

# DisplayLink Driver Uninstallation Script for CachyOS/Arch Linux
# This script removes DisplayLink and EVDI drivers completely

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if running as root
check_root() {
    if [ "$EUID" -eq 0 ]; then
        print_error "Please do not run this script as root. It will request sudo when needed."
        exit 1
    fi
}

# Function to stop and disable DisplayLink service
stop_displaylink_service() {
    print_info "Stopping DisplayLink service..."

    if systemctl is-active --quiet displaylink.service; then
        sudo systemctl stop displaylink.service
        print_success "DisplayLink service stopped"
    else
        print_info "DisplayLink service is not running"
    fi

    if systemctl is-enabled --quiet displaylink.service 2>/dev/null; then
        sudo systemctl disable displaylink.service
        print_success "DisplayLink service disabled"
    else
        print_info "DisplayLink service is not enabled"
    fi
}

# Function to unload EVDI module
unload_evdi_module() {
    print_info "Unloading EVDI kernel module..."

    if lsmod | grep -q evdi; then
        sudo rmmod evdi 2>/dev/null || print_warning "Could not unload EVDI module (may be in use)"
        print_success "EVDI module unloaded"
    else
        print_info "EVDI module is not loaded"
    fi
}

# Function to remove DisplayLink package
remove_displaylink() {
    print_info "Removing DisplayLink driver..."

    if pacman -Qs displaylink &> /dev/null; then
        sudo pacman -R --noconfirm displaylink
        print_success "DisplayLink driver removed"
    else
        print_info "DisplayLink driver is not installed"
    fi
}

# Function to remove EVDI packages
remove_evdi() {
    print_info "Removing EVDI packages..."

    if pacman -Qs evdi-dkms &> /dev/null; then
        sudo pacman -R --noconfirm evdi-dkms
        print_success "evdi-dkms package removed"
    elif pacman -Qs "^evdi$" &> /dev/null; then
        sudo pacman -R --noconfirm evdi
        print_success "evdi package removed"
    else
        print_info "No EVDI packages found"
    fi
}

# Function to clean up DKMS
cleanup_dkms() {
    print_info "Cleaning up DKMS modules..."

    if dkms status evdi &> /dev/null; then
        # Get all EVDI versions
        EVDI_VERSIONS=$(dkms status evdi | grep -oP 'evdi/\K[0-9.]+' | sort -u)

        for VERSION in $EVDI_VERSIONS; do
            print_info "Removing EVDI version $VERSION from DKMS..."
            sudo dkms remove evdi/$VERSION --all 2>/dev/null || true
        done

        print_success "DKMS cleanup completed"
    else
        print_info "No EVDI modules found in DKMS"
    fi
}

# Function to remove leftover files
cleanup_files() {
    print_info "Removing leftover files..."

    # Remove DKMS source directory
    if [ -d "/usr/src/evdi-"* ]; then
        sudo rm -rf /usr/src/evdi-*
        print_success "Removed DKMS source files"
    fi

    # Remove any leftover library files
    if [ -f "/usr/lib/libevdi.so" ] || [ -f "/usr/lib/libevdi.so.1" ]; then
        sudo rm -f /usr/lib/libevdi.so* 2>/dev/null || true
        print_success "Removed EVDI library files"
    fi

    print_success "Cleanup completed"
}

# Function to display final status
display_status() {
    echo ""
    echo "=========================================="
    print_success "DisplayLink Uninstallation Complete!"
    echo "=========================================="
    echo ""

    print_info "Verification:"
    echo ""

    # Check EVDI module
    if lsmod | grep -q evdi; then
        print_warning "EVDI module is still loaded (may require reboot)"
    else
        print_success "EVDI module is not loaded"
    fi

    # Check DisplayLink service
    if systemctl list-unit-files | grep -q displaylink.service; then
        print_warning "DisplayLink service file still exists (may require reboot)"
    else
        print_success "DisplayLink service removed"
    fi

    # Check packages
    if pacman -Qs displaylink &> /dev/null || pacman -Qs evdi &> /dev/null; then
        print_warning "Some DisplayLink/EVDI packages may still be installed"
        pacman -Qs displaylink evdi 2>/dev/null || true
    else
        print_success "All DisplayLink/EVDI packages removed"
    fi

    echo ""
    print_info "Note: If you installed any other packages that depend on DisplayLink,"
    print_info "you may need to remove them manually."
    echo ""
}

# Main uninstallation function
main() {
    echo "=========================================="
    echo "DisplayLink Driver Uninstallation Script"
    echo "For CachyOS/Arch Linux"
    echo "=========================================="
    echo ""

    check_root

    print_warning "This script will completely remove DisplayLink and EVDI drivers."
    read -p "Do you want to continue? (y/N): " -n 1 -r
    echo ""

    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Uninstallation cancelled by user."
        exit 0
    fi

    echo ""
    stop_displaylink_service
    unload_evdi_module
    remove_displaylink
    remove_evdi
    cleanup_dkms
    cleanup_files
    display_status

    echo ""
    print_success "Uninstallation completed successfully!"
    print_info "You may need to reboot for all changes to take effect."
    echo ""
}

# Run main function
main
