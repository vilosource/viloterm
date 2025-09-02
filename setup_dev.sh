#!/bin/bash

# ViloTerm Development Setup Script
# This script sets up everything needed to develop and run ViloTerm

set -e  # Exit on any error

echo "🚀 Setting up ViloTerm development environment..."
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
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

# Check if running on supported OS
check_os() {
    print_status "Checking operating system..."
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
        print_success "Detected Linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        print_success "Detected macOS"
    elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        OS="windows"
        print_success "Detected Windows"
    else
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
}

# Check if Flutter is already installed
check_flutter() {
    print_status "Checking for Flutter installation..."
    
    if command -v flutter &> /dev/null; then
        FLUTTER_VERSION=$(flutter --version | head -n1)
        print_success "Flutter already installed: $FLUTTER_VERSION"
        
        # Check if desktop is enabled
        if flutter config | grep -q "enable-linux-desktop: true" || 
           flutter config | grep -q "enable-macos-desktop: true" || 
           flutter config | grep -q "enable-windows-desktop: true"; then
            print_success "Desktop support is enabled"
            return 0
        else
            print_warning "Desktop support not enabled, will enable it"
            enable_flutter_desktop
            return 0
        fi
    else
        print_warning "Flutter not found, will install it"
        return 1
    fi
}

# Install Flutter
install_flutter() {
    print_status "Installing Flutter..."
    
    FLUTTER_DIR="$HOME/flutter"
    
    if [[ "$OS" == "linux" ]]; then
        FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.16.9-stable.tar.xz"
        cd "$HOME"
        curl -o flutter.tar.xz "$FLUTTER_URL"
        tar xf flutter.tar.xz
        rm flutter.tar.xz
        
    elif [[ "$OS" == "macos" ]]; then
        FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_3.16.9-stable.zip"
        cd "$HOME"
        curl -o flutter.zip "$FLUTTER_URL"
        unzip flutter.zip
        rm flutter.zip
        
    elif [[ "$OS" == "windows" ]]; then
        print_error "Windows setup not yet implemented in this script"
        print_status "Please manually install Flutter from: https://docs.flutter.dev/get-started/install/windows"
        exit 1
    fi
    
    # Add Flutter to PATH
    export PATH="$HOME/flutter/bin:$PATH"
    
    if [[ "$OS" == "linux" ]]; then
        # Add to bashrc if not already there
        if ! grep -q 'export PATH="$HOME/flutter/bin:$PATH"' ~/.bashrc; then
            echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
        fi
    elif [[ "$OS" == "macos" ]]; then
        # Add to zshrc if not already there
        if ! grep -q 'export PATH="$HOME/flutter/bin:$PATH"' ~/.zshrc; then
            echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.zshrc
        fi
    fi
    
    print_success "Flutter installed successfully"
}

# Enable Flutter desktop support
enable_flutter_desktop() {
    print_status "Enabling Flutter desktop support..."
    
    if [[ "$OS" == "linux" ]]; then
        flutter config --enable-linux-desktop
    elif [[ "$OS" == "macos" ]]; then
        flutter config --enable-macos-desktop
    elif [[ "$OS" == "windows" ]]; then
        flutter config --enable-windows-desktop
    fi
    
    print_success "Desktop support enabled"
}

# Check if system dependencies are installed
check_system_deps() {
    if [[ "$OS" == "linux" ]]; then
        local missing_deps=()
        
        # Check basic dependencies
        for pkg in curl git unzip xz-utils zip; do
            if ! dpkg -l | grep -q "^ii  $pkg "; then
                missing_deps+=($pkg)
            fi
        done
        
        # Check development dependencies
        for pkg in clang cmake ninja-build pkg-config libgtk-3-dev; do
            if ! dpkg -l | grep -q "^ii  $pkg "; then
                missing_deps+=($pkg)
            fi
        done
        
        # Check webkit (try both versions)
        if ! dpkg -l | grep -q "^ii  libwebkit2gtk-4.1-dev " && ! dpkg -l | grep -q "^ii  libwebkit2gtk-4.0-dev "; then
            if apt list libwebkit2gtk-4.1-dev 2>/dev/null | grep -q libwebkit2gtk-4.1-dev; then
                missing_deps+=(libwebkit2gtk-4.1-dev)
            else
                missing_deps+=(libwebkit2gtk-4.0-dev)
            fi
        fi
        
        # Check other deps
        for pkg in libblkid1 liblzma5 libglu1-mesa; do
            if ! dpkg -l | grep -q "^ii  $pkg "; then
                missing_deps+=($pkg)
            fi
        done
        
        if [[ ${#missing_deps[@]} -eq 0 ]]; then
            print_success "All system dependencies already installed"
            return 0
        else
            print_status "Missing dependencies: ${missing_deps[*]}"
            return 1
        fi
        
    elif [[ "$OS" == "macos" ]]; then
        if command -v brew &> /dev/null && brew list curl git &> /dev/null; then
            print_success "All system dependencies already installed"
            return 0
        else
            return 1
        fi
    fi
    
    return 1
}

# Install system dependencies
install_system_deps() {
    print_status "Checking system dependencies..."
    
    if check_system_deps; then
        return 0
    fi
    
    print_status "Installing missing system dependencies..."
    
    if [[ "$OS" == "linux" ]]; then
        # Update package list
        sudo apt-get update
        
        # Get missing packages
        local missing_deps=()
        
        # Check and collect missing basic dependencies
        for pkg in curl git unzip xz-utils zip libglu1-mesa; do
            if ! dpkg -l | grep -q "^ii  $pkg "; then
                missing_deps+=($pkg)
            fi
        done
        
        # Check and collect missing development dependencies
        for pkg in clang cmake ninja-build pkg-config libgtk-3-dev libblkid1 liblzma5; do
            if ! dpkg -l | grep -q "^ii  $pkg "; then
                missing_deps+=($pkg)
            fi
        done
        
        # Check webkit
        if ! dpkg -l | grep -q "^ii  libwebkit2gtk-4.1-dev " && ! dpkg -l | grep -q "^ii  libwebkit2gtk-4.0-dev "; then
            if apt list libwebkit2gtk-4.1-dev 2>/dev/null | grep -q libwebkit2gtk-4.1-dev; then
                missing_deps+=(libwebkit2gtk-4.1-dev)
            else
                missing_deps+=(libwebkit2gtk-4.0-dev)
            fi
        fi
        
        # Install only missing packages
        if [[ ${#missing_deps[@]} -gt 0 ]]; then
            print_status "Installing: ${missing_deps[*]}"
            sudo apt-get install -y "${missing_deps[@]}"
        fi
            
        print_success "Linux dependencies installed"
        
    elif [[ "$OS" == "macos" ]]; then
        # Check if Homebrew is installed
        if ! command -v brew &> /dev/null; then
            print_status "Installing Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        else
            print_success "Homebrew already installed"
        fi
        
        # Install missing dependencies
        local missing_deps=()
        for pkg in curl git; do
            if ! brew list $pkg &> /dev/null; then
                missing_deps+=($pkg)
            fi
        done
        
        if [[ ${#missing_deps[@]} -gt 0 ]]; then
            print_status "Installing: ${missing_deps[*]}"
            brew install "${missing_deps[@]}"
        else
            print_success "All brew dependencies already installed"
        fi
        
        print_success "macOS dependencies ready"
        
    elif [[ "$OS" == "windows" ]]; then
        print_warning "Windows system dependencies must be installed manually"
        print_status "Required: Visual Studio 2019 or later with C++ development tools"
    fi
}

# Install Flutter dependencies
install_flutter_deps() {
    print_status "Checking Flutter project dependencies..."
    
    # Check if dependencies are already installed
    if [[ -f "pubspec.lock" && -d ".dart_tool" ]]; then
        print_success "Flutter dependencies already installed"
        return 0
    fi
    
    print_status "Installing Flutter project dependencies..."
    if ! flutter pub get; then
        print_error "Failed to install Flutter dependencies"
        exit 1
    fi
    
    print_success "Flutter dependencies installed"
}

# Run Flutter doctor
run_flutter_doctor() {
    print_status "Running Flutter doctor to check setup..."
    echo ""
    
    flutter doctor
    
    echo ""
    print_status "If you see any issues above, please resolve them before running the app"
}

# Create fonts directory and add placeholder
setup_fonts() {
    print_status "Setting up fonts directory..."
    
    if [[ -d "fonts" && -f "fonts/README.md" ]]; then
        print_success "Fonts directory already exists"
        return 0
    fi
    
    mkdir -p fonts
    
    # Create a note about fonts
    cat > fonts/README.md << EOF
# Fonts Directory

This directory should contain the JetBrains Mono font files referenced in pubspec.yaml:

- JetBrainsMono-Regular.ttf
- JetBrainsMono-Bold.ttf

Download from: https://www.jetbrains.com/lp/mono/

Or the app will fall back to system monospace fonts.
EOF
    
    print_success "Fonts directory created (fonts are optional)"
}

# Show usage instructions
show_usage() {
    echo ""
    echo "🎉 Setup completed successfully!"
    echo ""
    echo -e "${GREEN}Next steps:${NC}"
    echo "1. Restart your terminal or run: source ~/.bashrc"
    echo "2. Run the app with: flutter run -d linux"
    echo "   (or -d macos, -d windows depending on your platform)"
    echo ""
    echo -e "${BLUE}Available commands:${NC}"
    echo "  flutter devices          - List available devices"
    echo "  flutter run -d linux     - Run on Linux desktop"
    echo "  flutter run -d macos     - Run on macOS desktop"
    echo "  flutter run -d windows   - Run on Windows desktop"
    echo "  flutter build linux      - Build release for Linux"
    echo "  flutter doctor           - Check Flutter installation"
    echo ""
    echo -e "${YELLOW}Note:${NC} If this is your first terminal session after setup,"
    echo "you may need to restart your terminal for PATH changes to take effect."
}

# Main setup flow
main() {
    echo "ViloTerm Development Setup"
    echo "=========================="
    echo ""
    
    check_os
    
    # Install system dependencies first
    install_system_deps
    
    # Check and install Flutter
    if ! check_flutter; then
        install_flutter
        enable_flutter_desktop
        
        # Verify Flutter is now available
        if ! command -v flutter &> /dev/null; then
            print_error "Flutter installation failed - command not found"
            print_status "Please restart your terminal and run the script again"
            exit 1
        fi
    fi
    
    # Setup project
    setup_fonts
    install_flutter_deps
    
    # Final checks
    run_flutter_doctor
    
    show_usage
}

# Run main function
main "$@"