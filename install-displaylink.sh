#!/bin/bash

# DisplayLink Driver Installation Script for CachyOS/Arch Linux
# This script installs DisplayLink and EVDI drivers with proper dependencies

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

# Function to check if yay is installed
check_aur_helper() {
    if ! command -v yay &> /dev/null; then
        print_error "yay AUR helper is not installed. Please install it first."
        print_info "You can install yay by running:"
        print_info "  sudo pacman -S --needed git base-devel"
        print_info "  git clone https://aur.archlinux.org/yay.git"
        print_info "  cd yay && makepkg -si"
        exit 1
    fi
    print_success "AUR helper (yay) found"
}

# Function to check kernel headers
check_kernel_headers() {
    print_info "Checking for kernel headers..."

    KERNEL_VERSION=$(uname -r)
    KERNEL_NAME=$(echo $KERNEL_VERSION | sed 's/-[0-9]*-/-/')

    if pacman -Qs linux-cachyos-headers &> /dev/null; then
        print_success "Kernel headers are installed"
    else
        print_warning "Kernel headers not found. Installing..."
        sudo pacman -S --needed --noconfirm linux-cachyos-headers
    fi
}

# Function to check and install DKMS
check_dkms() {
    print_info "Checking for DKMS..."

    if ! pacman -Qs dkms &> /dev/null; then
        print_warning "DKMS not found. Installing..."
        sudo pacman -S --needed --noconfirm dkms
    else
        print_success "DKMS is installed"
    fi
}

# Function to remove old evdi package
remove_old_evdi() {
    print_info "Checking for old EVDI installation..."

    if pacman -Qs "^evdi$" &> /dev/null; then
        print_warning "Found old evdi package. Removing..."
        sudo pacman -Rdd --noconfirm evdi
        print_success "Old evdi package removed"
    fi
}

# Function to install evdi-dkms
install_evdi_dkms() {
    print_info "Installing evdi-dkms..."

    # Create temporary directory
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR"

    # Download and build evdi-dkms
    yay -G evdi-dkms
    cd evdi-dkms

    # Build the package
    makepkg -si --noconfirm

    # Clean up
    cd ~
    rm -rf "$TEMP_DIR"

    print_success "evdi-dkms installed successfully"
}

# Function to install DisplayLink
install_displaylink() {
    print_info "Installing DisplayLink driver..."

    if pacman -Qs displaylink &> /dev/null; then
        print_info "DisplayLink is already installed. Reinstalling to ensure compatibility..."
        yay -S --noconfirm displaylink
    else
        yay -S --noconfirm displaylink
    fi

    print_success "DisplayLink driver installed successfully"
}

# Function to build EVDI module for current kernel
build_evdi_module() {
    print_info "Building EVDI module for current kernel..."

    KERNEL_VERSION=$(uname -r)

    if sudo dkms status evdi | grep -q "installed"; then
        print_success "EVDI module already built"
    else
        EVDI_VERSION=$(pacman -Qi evdi-dkms | grep Version | awk '{print $3}' | cut -d'-' -f1)
        sudo dkms install evdi/$EVDI_VERSION -k $KERNEL_VERSION
        print_success "EVDI module built for kernel $KERNEL_VERSION"
    fi
}

# Function to load EVDI module
load_evdi_module() {
    print_info "Loading EVDI kernel module..."

    if lsmod | grep -q evdi; then
        print_success "EVDI module is already loaded"
    else
        sudo modprobe evdi
        print_success "EVDI module loaded"
    fi
}

# Function to enable and start DisplayLink service
setup_displaylink_service() {
    print_info "Setting up DisplayLink service..."

    # Enable service
    sudo systemctl enable displaylink.service
    print_success "DisplayLink service enabled for auto-start on boot"

    # Start service
    sudo systemctl start displaylink.service
    print_success "DisplayLink service started"

    # Wait a moment for service to initialize
    sleep 2

    # Check service status
    if systemctl is-active --quiet displaylink.service; then
        print_success "DisplayLink service is running"
    else
        print_warning "DisplayLink service may have issues. Checking status..."
        systemctl status displaylink.service --no-pager
    fi
}

# Function to display final status
display_status() {
    echo ""
    echo "=========================================="
    print_success "DisplayLink Installation Complete!"
    echo "=========================================="
    echo ""

    print_info "Current Status:"
    echo ""

    # EVDI module status
    if lsmod | grep -q evdi; then
        print_success "EVDI Module: Loaded"
        lsmod | grep evdi | awk '{print "             Version: " $1 " (Size: " $2 " bytes, Used by: " $3 " processes)"}'
    else
        print_error "EVDI Module: Not loaded"
    fi

    echo ""

    # DisplayLink service status
    if systemctl is-active --quiet displaylink.service; then
        print_success "DisplayLink Service: Active and running"
    else
        print_error "DisplayLink Service: Not running"
    fi

    echo ""

    # DKMS status
    print_info "DKMS Status:"
    dkms status evdi 2>/dev/null || print_warning "DKMS status not available"

    echo ""
    echo "=========================================="
    print_info "Usage Instructions:"
    echo "=========================================="
    echo ""
    echo "1. Plug in your DisplayLink device (dock, adapter, etc.)"
    echo "2. The device should be automatically detected"
    echo "3. Configure displays using your desktop environment's display settings"
    echo ""
    echo "Useful commands:"
    echo "  - Check service status:  systemctl status displaylink.service"
    echo "  - Restart service:       sudo systemctl restart displaylink.service"
    echo "  - View logs:             journalctl -u displaylink.service -f"
    echo "  - Check EVDI module:     lsmod | grep evdi"
    echo "  - Check DKMS status:     dkms status evdi"
    echo ""
}

# Main installation function
main() {
    echo "=========================================="
    echo "DisplayLink Driver Installation Script"
    echo "For CachyOS/Arch Linux"
    echo "=========================================="
    echo ""

    check_root
    check_aur_helper
    check_dkms
    check_kernel_headers

    echo ""
    print_warning "This script will install DisplayLink and EVDI drivers."
    read -p "Do you want to continue? (y/N): " -n 1 -r
    echo ""

    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installation cancelled by user."
        exit 0
    fi

    echo ""
    remove_old_evdi
    install_evdi_dkms
    install_displaylink
    build_evdi_module
    load_evdi_module
    setup_displaylink_service

    echo ""
    display_status

    echo ""
    print_success "Installation completed successfully!"
    print_info "The EVDI module will be automatically rebuilt when your kernel updates."
    echo ""
}

# Run main function
main
