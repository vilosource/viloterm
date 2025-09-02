#!/bin/bash

# Quick test script for ViloTerm
# Runs the app if Flutter is already set up

set -e

echo "🧪 Testing ViloTerm..."

# Check if Flutter is available
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter not found. Please run ./setup_dev.sh first"
    exit 1
fi

# Check if dependencies are installed
if [ ! -d ".dart_tool" ]; then
    echo "📦 Installing dependencies..."
    flutter pub get
fi

# Check available devices
echo "🔍 Available devices:"
flutter devices

echo ""
echo "🚀 Starting ViloTerm..."

# Try to run on Linux first, fall back to any available desktop
if flutter devices | grep -q "linux"; then
    flutter run -d linux
elif flutter devices | grep -q "macos"; then
    flutter run -d macos  
elif flutter devices | grep -q "windows"; then
    flutter run -d windows
else
    echo "❌ No desktop device found. Make sure desktop support is enabled:"
    echo "   flutter config --enable-linux-desktop"
    echo "   flutter config --enable-macos-desktop"  
    echo "   flutter config --enable-windows-desktop"
    exit 1
fi