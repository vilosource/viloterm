# Terminal Content Provider

## Overview

The Terminal Content Provider enables terminal emulation within ViloTerm, supporting both local terminal sessions and SSH connections. It provides a full-featured terminal experience with command history, clipboard operations, and theme customization.

## Features

- **Local Terminal Emulation**: Built-in terminal with command simulation
- **SSH Connections**: Support for remote SSH sessions (simulation in current implementation)
- **Command History**: Navigate through previous commands with up/down arrows
- **Clipboard Operations**: Copy/paste functionality with system clipboard
- **Theme Support**: Light and dark terminal themes
- **Font Size Control**: Adjustable terminal font size
- **Search Functionality**: Search within terminal output buffer
- **Session Management**: Multiple independent terminal sessions
- **Auto-cleanup**: Inactive terminals are automatically cleaned up after 30 minutes

## Architecture

### Provider Class: `TerminalContentProvider`

The main provider class extends `ContentProvider` and manages terminal instances:

```dart
class TerminalContentProvider extends ContentProvider {
  // Terminal instance management
  final Map<String, Terminal> _terminals = {};
  
  // Command history per terminal
  final Map<String, List<String>> _commandHistory = {};
  
  // Terminal output buffers
  final Map<String, String> _terminalBuffers = {};
  
  // Activity tracking for cleanup
  final Map<String, DateTime> _lastActivityTime = {};
}
```

### Widget Class: `TerminalContentWidget`

The UI component that displays the terminal with toolbar controls:

```dart
class TerminalContentWidget extends StatefulWidget {
  final TabModel tab;
  final TerminalContentProvider provider;
  // Optional callbacks for custom behavior
}
```

## Usage

### Basic Terminal Creation

```dart
// Create provider instance
final terminalProvider = TerminalContentProvider();

// Initialize provider
await terminalProvider.initialize();

// Create a new local terminal tab
final tab = await terminalProvider.createNewTerminalTab();

// Build the content widget
final widget = terminalProvider.buildContent(context, tab);
```

### SSH Connection

```dart
// Create SSH connection tab
final sshTab = await terminalProvider.createSSHTab(
  host: '192.168.1.100',
  port: 22,
  username: 'myuser',
);

// Validate connection parameters
final isValid = terminalProvider.validateSSHConnection(
  host: '192.168.1.100',
  port: 22,
  username: 'myuser',
);

// Connect to SSH server
await terminalProvider.connectSSH(sshTab);

// Disconnect when done
await terminalProvider.disconnectSSH(sshTab);
```

### Command Handling

```dart
// Handle user command input
await terminalProvider.handleCommand(tab, 'ls -la');

// Get command history
final history = terminalProvider.getCommandHistory(tab);

// Navigate history
final previousCmd = await terminalProvider.getPreviousCommand(tab);
final nextCmd = await terminalProvider.getNextCommand(tab);
```

### Terminal Operations

```dart
// Write text to terminal
await terminalProvider.writeToTerminal(tab, 'Hello, Terminal!');

// Clear terminal screen
await terminalProvider.clearTerminal(tab);

// Reset terminal (clear and show welcome)
await terminalProvider.resetTerminal(tab);
```

### Clipboard Operations

```dart
// Copy terminal content
final content = await terminalProvider.copyTerminalContent(tab);

// Paste to terminal
await terminalProvider.pasteToTerminal(tab, 'Pasted text');

// Copy selected text only
final selection = await terminalProvider.copySelection(tab);
```

### Search

```dart
// Search within terminal buffer
final results = await terminalProvider.search(
  tab,
  'search query',
  SearchOptions(
    caseSensitive: false,
  ),
);

for (final result in results) {
  print('Found at line ${result.line}: ${result.matchedText}');
}
```

### Theme and Appearance

```dart
// Get terminal theme
final darkTheme = terminalProvider.getTerminalTheme(isDark: true);
final lightTheme = terminalProvider.getTerminalTheme(isDark: false);

// Adjust font size
terminalProvider.setFontSize(14);
terminalProvider.increaseFontSize();
terminalProvider.decreaseFontSize();

// Current font size
final currentSize = terminalProvider.fontSize;
```

## Built-in Commands

The terminal provider simulates the following commands:

| Command | Description |
|---------|-------------|
| `help` | Show available commands |
| `clear` | Clear terminal screen |
| `echo <text>` | Echo text to terminal |
| `pwd` | Print working directory |
| `ls` | List directory contents (simulated) |
| `date` | Show current date and time |
| `whoami` | Display current user |
| `exit` | Close terminal session |

## Capabilities

The Terminal Content Provider has the following capabilities:

| Capability | Supported | Description |
|------------|-----------|-------------|
| Editable | ✅ | Can input commands |
| Saveable | ❌ | Terminal sessions not saveable |
| Reloadable | ✅ | Can restart terminal |
| Searchable | ✅ | Can search terminal output |
| Printable | ❌ | Terminal printing not supported |
| Context Menu | ✅ | Has copy/paste menu |

## Performance Optimizations

### Terminal Caching

Terminal instances are cached per tab to avoid recreation:
- Terminals persist for the tab lifetime
- Reused when switching between tabs
- Automatic cleanup of inactive terminals

### Buffer Management

Terminal output is managed efficiently:
- Maximum 10,000 lines per terminal
- Output captured to internal buffers
- Buffers cleared on terminal reset

### Inactive Terminal Cleanup

Terminals inactive for 30 minutes are automatically disposed:
- Frees memory from unused terminals
- Activity tracked on every operation
- Cleanup runs on terminal creation

### Command History Limits

Command history is limited to prevent memory issues:
- Maximum 100 commands per terminal
- Oldest commands removed when limit exceeded
- Duplicate consecutive commands not stored

## State Management

### Serialization

```dart
// Serialize terminal state
final state = await terminalProvider.serializeState(tab);
// Returns: {
//   'buffer': 'terminal output...',
//   'cwd': '/home/user',
//   'history': ['ls', 'pwd'],
//   'scrollPosition': 150.0,
//   'type': 'local',
//   // SSH fields if applicable
// }
```

### Restoration

```dart
// Restore terminal state
await terminalProvider.restoreState(newTab, state);
// Restores buffer, history, scroll position, etc.
```

## Error Handling

The provider includes comprehensive error handling:

### Invalid Commands
- Shows "command not found" message
- Suggests using "help" command
- Doesn't crash terminal session

### SSH Connection Failures
- Validates connection parameters
- Shows connection status
- Allows reconnection attempts

### Terminal Creation Errors
- Gracefully handles creation failures
- Returns valid terminal instance
- Logs errors for debugging

## Testing

### Unit Tests

Located in `test/unit/providers/terminal_content_provider_test.dart`:
- Provider identification and metadata
- Terminal management and lifecycle
- Command handling and history
- SSH connection validation
- Search functionality
- State serialization/restoration
- Clipboard operations

### Widget Tests

Located in `test/unit/widgets/terminal_content_widget_test.dart`:
- UI component rendering
- Toolbar button interactions
- Status indicator display
- Context menu functionality
- Theme compatibility
- SSH-specific controls

### Integration Tests

Located in `test/integration/terminal_provider_integration_test.dart`:
- Plugin registration and discovery
- Multi-terminal management
- Command history integration
- SSH connection lifecycle
- State persistence
- Performance benchmarks
- Error recovery

## Configuration

### Terminal Settings

Default configuration values:
- **Font Size**: 12px (min: 8px, max: 24px)
- **Max History**: 100 commands
- **Max Buffer Lines**: 10,000 lines
- **Inactivity Timeout**: 30 minutes

### Theme Colors

The provider includes two built-in themes:

**Dark Theme**:
- Background: #000000
- Foreground: #E0E0E0
- Selection: #3A3A3A

**Light Theme**:
- Background: #FFFFFF
- Foreground: #000000
- Selection: #E0E0E0

## Migration from Legacy Implementation

The Terminal Content Provider replaces the previous `TerminalTab` widget with a plugin-based architecture:

### Key Changes

1. **Plugin Architecture**: Now implements the ContentProvider interface
2. **State Management**: Centralized state in TabModel metadata
3. **Terminal Caching**: Improved performance with instance reuse
4. **Command Processing**: Enhanced command recognition and handling
5. **Buffer Management**: Efficient output capture and storage
6. **Activity Tracking**: Automatic cleanup of inactive terminals

### Migration Steps

1. Remove old `TerminalTab` imports
2. Register `TerminalContentProvider` with PluginManager
3. Update tab creation to use provider methods
4. Replace direct Terminal usage with provider methods

## API Reference

### TerminalContentProvider

#### Properties
- `providerId`: Returns 'terminal'
- `displayName`: Returns 'Terminal'
- `icon`: Returns Icons.terminal
- `capabilities`: Returns content capabilities
- `isInitialized`: Check initialization status
- `isDisposed`: Check disposal status
- `fontSize`: Current font size setting

#### Methods
- `initialize()`: Initialize the provider
- `dispose()`: Clean up resources
- `createNewTerminalTab()`: Create local terminal tab
- `createSSHTab(host, port, username)`: Create SSH tab
- `buildContent(context, tab)`: Build content widget
- `getOrCreateTerminal(tab)`: Get or create terminal instance
- `handleCommand(tab, command)`: Process command input
- `writeToTerminal(tab, text)`: Write text to terminal
- `clearTerminal(tab)`: Clear terminal screen
- `resetTerminal(tab)`: Reset terminal session
- `validateSSHConnection(...)`: Validate SSH parameters
- `connectSSH(tab)`: Connect to SSH server
- `disconnectSSH(tab)`: Disconnect SSH session
- `search(tab, query, options)`: Search terminal buffer
- `serializeState(tab)`: Serialize terminal state
- `restoreState(tab, state)`: Restore terminal state

### TerminalContentWidget

#### Properties
- `tab`: The TabModel to display
- `provider`: The TerminalContentProvider instance
- `onCopy`: Optional copy callback
- `onPaste`: Optional paste callback
- `onReset`: Optional reset callback
- `onDisconnect`: Optional disconnect callback
- `onFocusRequest`: Optional focus request callback
- `onSearch`: Optional search callback
- `showFontSizeControls`: Show font size buttons
- `showSearchBar`: Show search input field

## Future Enhancements

Planned improvements for the Terminal Content Provider:

1. **Real PTY Support**: Integration with actual pseudo-terminal
2. **SSH Library Integration**: Real SSH connections using dartssh2
3. **Terminal Multiplexing**: Split panes and tabs within terminal
4. **Advanced Command Processing**: Full shell command support
5. **File Transfer**: SCP/SFTP support for SSH connections
6. **Terminal Recording**: Record and replay terminal sessions
7. **Custom Key Bindings**: User-defined keyboard shortcuts
8. **Terminal Profiles**: Save connection profiles
9. **Syntax Highlighting**: Color coding for different file types
10. **Auto-completion**: Command and path auto-completion
11. **Terminal Sharing**: Collaborative terminal sessions
12. **Export Options**: Export terminal output to file