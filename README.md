# ViloTerm

A VSCode-like terminal and HTML viewer application built with Flutter. Features a modern IDE-style interface with split panes, tabs, integrated terminal with SSH support, and HTML viewing capabilities.

## Features

### Core Layout
- **VSCode-style UI**: Familiar interface with sidebar, main editor area, bottom panel, and right panel
- **Flexible Pane System**: Split panes horizontally and vertically
- **Tabbed Interface**: Multiple tabs per pane with drag & drop support
- **Resizable Panels**: All panels can be resized and collapsed

### Terminal Features
- **Real Terminal Emulator**: Full PTY-based terminal with real shell integration
- **Cross-Platform Shells**: Automatic detection (bash/zsh on Unix, PowerShell/cmd on Windows)
- **Interactive Programs**: Full support for vim, nano, htop, and other TUI applications
- **SSH Support**: Connect to remote servers via SSH
- **Multiple Sessions**: Run multiple independent terminal sessions in tabs
- **Terminal Themes**: Light and dark themes with full ANSI color support
- **Copy/Paste Support**: Full clipboard integration
- **Command Execution**: Run any system command, not limited to predefined ones

### HTML Viewer
- **WebView Integration**: Full browser engine for complex HTML/CSS/JS
- **Local File Support**: Open and view local HTML files
- **URL Navigation**: Browse web pages directly
- **Navigation Controls**: Back, forward, refresh, and home buttons

## Architecture

```
lib/
├── main.dart                    # Application entry point
├── screens/
│   └── app_shell.dart          # Main application shell
├── widgets/
│   ├── sidebar.dart            # Left sidebar with activity icons
│   ├── editor_area.dart        # Main editor area with tabs
│   ├── tab_bar.dart            # Tab bar implementation
│   ├── bottom_panel.dart       # Bottom panel (terminal, output, etc.)
│   ├── right_panel.dart        # Right panel (outline, properties)
│   ├── welcome_tab.dart        # Welcome screen
│   ├── html_viewer_tab.dart    # HTML viewer implementation
│   ├── enhanced_terminal_widget.dart  # Enhanced terminal UI with toolbar
│   └── terminal_content_widget.dart   # Terminal content display
├── services/
│   └── pty_service.dart        # PTY (Pseudo Terminal) service for real shells
├── providers/
│   ├── layout_provider.dart    # Layout state management
│   ├── editor_provider.dart    # Editor/tab state management
│   └── terminal_content_provider.dart  # Terminal lifecycle and PTY management
└── core/
    └── terminal/               # Terminal architecture components
```

For detailed terminal architecture, see [Terminal Architecture Documentation](docs/terminal_architecture.md)

## Quick Start

### **New Developer Setup (First Time)**
```bash
# Clone the repository (if not done already)
# git clone <repository-url>
# cd viloterm

# Run the automated setup script
./setup_dev.sh
```

The setup script will automatically:
- ✅ Install Flutter (if not present)
- ✅ Enable desktop support  
- ✅ Install all system dependencies
- ✅ Download project dependencies
- ✅ Verify everything is working

### **Testing the App**
```bash
# Quick test (if Flutter already set up)
./test_app.sh

# Or manually
flutter run -d linux    # or macos/windows
```

## Manual Setup (Alternative)

If you prefer to set up manually or the script doesn't work:

### Prerequisites
1. **Install Flutter**: Download from [flutter.dev](https://flutter.dev)
2. **Enable Desktop Support**:
   ```bash
   flutter config --enable-linux-desktop
   flutter config --enable-windows-desktop  
   flutter config --enable-macos-desktop
   ```

### Platform-Specific Dependencies

#### Linux
```bash
sudo apt-get update
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libwebkit2gtk-4.0-dev
```

#### Windows
- Install Visual Studio 2019+ with C++ development tools
- Windows 10 version 1903 or later

#### macOS  
- Xcode 12.0 or later
- macOS 10.14 or later

### Install Project Dependencies
```bash
flutter pub get
```

### Run the Application
```bash
# Check available devices
flutter devices

# Run on your platform
flutter run -d linux      # Linux
flutter run -d windows    # Windows  
flutter run -d macos      # macOS

# Build for release
flutter build linux --release
```

## Usage

### Opening Files
1. Click on the **Explorer** icon in the sidebar
2. Select "Open HTML" to browse for HTML files
3. Files open in new tabs in the main editor area

### Using the Terminal
1. Click the **Terminal** icon in the sidebar
2. Select "New Terminal" for a local terminal
3. Select "SSH Connections" to connect to remote servers

### SSH Connection
1. From the terminal sidebar, click "SSH Connections"
2. Enter connection details:
   - Host: IP address or hostname
   - Port: SSH port (default 22)
   - Username: Your SSH username
   - Password: Your SSH password
3. Click "Connect" to establish connection

### Splitting Panes
1. Right-click on a tab or use the tab menu (⋮)
2. Select "Split Horizontal" or "Split Vertical"
3. Drag tabs between panes to reorganize

### Keyboard Shortcuts (Planned)
- `Ctrl+\` - Toggle sidebar
- `Ctrl+B` - Toggle bottom panel
- `Ctrl+Shift+E` - Focus explorer
- `Ctrl+Tab` - Switch tabs
- `Ctrl+W` - Close current tab

## Development

### Documentation
- [Terminal Architecture](docs/terminal_architecture.md) - Detailed PTY-based terminal implementation
- [Terminal Developer Guide](docs/terminal_developer_guide.md) - Guide for extending terminal functionality
- [Development Workflow](docs/DEVELOPMENT_WORKFLOW.md) - TDD workflow and automation

### State Management
The app uses Riverpod for state management with providers for:
- **LayoutProvider**: Manages panel visibility and sizes
- **EditorProvider**: Manages tabs, panes, and active content
- **TerminalContentProvider**: Manages terminal instances and PTY lifecycle

### Terminal Development
The terminal uses a real PTY (Pseudo Terminal) backend:
```dart
// Create a new terminal
final pty = PTYService.createLocalTerminal();
final terminal = Terminal();

// Connect terminal to PTY
terminal.onOutput = (data) => pty.write(utf8.encode(data));
pty.output.listen((data) => terminal.write(String.fromCharCodes(data)));
```

For more details, see the [Terminal Developer Guide](docs/terminal_developer_guide.md).

### Adding New Tab Types
1. Create a new widget in `lib/widgets/`
2. Add the tab type to the `TabType` enum in `editor_provider.dart`
3. Handle the new type in `EditorArea._buildTabContent()`

### Customizing Themes
Modify the theme in `main.dart`:
```dart
theme: ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.blue,
    brightness: Brightness.dark,
  ),
  // Add your customizations here
)
```

## Troubleshooting

### Flutter not found
Make sure Flutter is in your PATH:
```bash
export PATH="$PATH:/path/to/flutter/bin"
```

### Linux: GTK errors
Install required GTK libraries:
```bash
sudo apt-get install libgtk-3-0 libblkid1 liblzma5
```

### WebView not working
- **Linux**: Requires webkit2gtk
  ```bash
  sudo apt-get install libwebkit2gtk-4.0-dev
  ```
- **Windows**: Should work out of the box
- **macOS**: Requires macOS 10.11 or later

### SSH Connection Issues
- Ensure the SSH server is running on the target machine
- Check firewall settings
- Verify credentials are correct
- For key-based auth, this will need additional implementation

## Future Enhancements

### Planned Features
- [ ] File explorer tree view
- [ ] Syntax highlighting for code
- [ ] Git integration
- [x] Multiple terminal types (PowerShell, bash, zsh, cmd) - **COMPLETED**
- [x] Real terminal with PTY support - **COMPLETED**
- [ ] Terminal profiles and saved configurations
- [ ] Split terminal panes
- [ ] Theme customization UI
- [ ] Settings/preferences panel
- [ ] Extension system
- [ ] Markdown preview
- [ ] JSON viewer
- [ ] Search and replace across files

### Known Limitations
- SSH currently only supports password authentication
- WebView performance varies by platform
- File explorer tree view not yet implemented

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## License

This project is open source. Feel free to use and modify as needed.

## Credits

Built with:
- [Flutter](https://flutter.dev/) - UI framework
- [xterm](https://pub.dev/packages/xterm) - Terminal display and emulation
- [flutter_pty](https://pub.dev/packages/flutter_pty) - PTY for real terminal backend
- [dartssh2](https://pub.dev/packages/dartssh2) - SSH client
- [webview_flutter](https://pub.dev/packages/webview_flutter) - Web view
- [Riverpod](https://pub.dev/packages/riverpod) - State management
- [multi_split_view](https://pub.dev/packages/multi_split_view) - Split view layout