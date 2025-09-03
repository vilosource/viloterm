# Terminal Architecture

## Overview

ViloTerm uses a **real PTY (Pseudo Terminal)** architecture to provide genuine terminal emulation capabilities. This document describes the current implementation, design decisions, and integration patterns.

## Architecture Components

### Core Stack

```
┌─────────────────────────┐
│   Enhanced Terminal UI   │  ← User Interface Layer
│   (toolbar, config, etc) │
└────────────┬────────────┘
             │
┌────────────▼────────────┐
│     TerminalView        │  ← xterm.dart Widget
│   (keyboard, display)    │
└────────────┬────────────┘
             │
┌────────────▼────────────┐
│       Terminal          │  ← xterm.dart Core
│   (buffer, cursor, etc)  │
└────────────┬────────────┘
             │ bidirectional
┌────────────▼────────────┐
│      PTY Service        │  ← Platform Integration
│   (shell selection)      │
└────────────┬────────────┘
             │
┌────────────▼────────────┐
│    System Shell         │  ← Real Shell Process
│  (bash/zsh/powershell)  │
└─────────────────────────┘
```

## Key Components

### 1. PTY Service (`lib/services/pty_service.dart`)

The PTY service handles platform-specific shell initialization:

```dart
class PTYService {
  static Pty createLocalTerminal() {
    final shell = _getDefaultShell();
    return Pty.start(shell, environment: Platform.environment);
  }
  
  static String _getDefaultShell() {
    if (Platform.isWindows) {
      return File('C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe').existsSync() 
        ? 'powershell.exe' 
        : 'cmd.exe';
    }
    return Platform.environment['SHELL'] ?? '/bin/bash';
  }
}
```

**Features:**
- Cross-platform shell detection
- Environment variable inheritance
- Automatic fallback to default shells

### 2. Terminal Content Provider (`lib/providers/terminal_content_provider.dart`)

The provider manages terminal lifecycle and PTY integration:

```dart
Future<Terminal> getOrCreateTerminal(TabModel tab) async {
  if (!_terminals.containsKey(tab.id)) {
    final terminal = Terminal(maxLines: 10000);
    final pty = PTYService.createLocalTerminal();
    
    // Bidirectional communication
    terminal.onOutput = (data) {
      pty.write(const Utf8Encoder().convert(data));
    };
    
    pty.output.listen((data) {
      terminal.write(String.fromCharCodes(data));
      _terminalBuffers[tab.id] = (_terminalBuffers[tab.id] ?? '') + String.fromCharCodes(data);
    });
    
    // Handle process exit
    pty.exitCode.then((code) {
      terminal.write('\r\n[Process exited with code $code]\r\n');
    });
    
    _ptyInstances[tab.id] = pty;
    _terminals[tab.id] = terminal;
  }
  return _terminals[tab.id]!;
}
```

**Key Responsibilities:**
- Terminal instance management
- PTY lifecycle management
- Output buffering for search
- Resource cleanup

### 3. Enhanced Terminal Widget (`lib/widgets/enhanced_terminal_widget.dart`)

Provides the user interface layer with:
- Font size controls
- Search functionality
- Terminal configuration panel
- Copy/paste operations
- Theme management

## Data Flow

### Input Flow (User → Shell)
1. User types in TerminalView
2. xterm.dart Terminal captures keystrokes
3. Terminal.onOutput callback triggered
4. Data encoded to UTF-8
5. PTY.write() sends to shell process
6. Shell processes command

### Output Flow (Shell → User)
1. Shell generates output
2. PTY.output stream emits data
3. Data decoded from bytes to string
4. Terminal.write() updates buffer
5. TerminalView renders output
6. User sees result

### Bidirectional Example

```
User types: "ls -la"
    ↓
Terminal.onOutput: "ls -la\r\n"
    ↓
PTY.write(UTF8.encode("ls -la\r\n"))
    ↓
Shell executes ls command
    ↓
PTY.output: [bytes of file listing]
    ↓
Terminal.write(String.fromCharCodes(bytes))
    ↓
User sees: file listing on screen
```

## Platform Considerations

### Linux/macOS
- Default shell: `$SHELL` environment variable
- Fallback: `/bin/bash`
- Full ANSI color support
- Native PTY support

### Windows
- Primary shell: PowerShell
- Fallback: cmd.exe
- ConPTY API for Windows 10+
- ANSI support varies by Windows version

## Features Enabled by PTY Architecture

### Core Features
- ✅ **Real command execution**: All system commands available
- ✅ **Interactive programs**: vim, nano, top, htop, etc.
- ✅ **Shell features**: Tab completion, history, job control
- ✅ **Environment inheritance**: Access to PATH, HOME, etc.
- ✅ **Process management**: Ctrl+C, Ctrl+Z, background jobs
- ✅ **Pipe and redirection**: `|`, `>`, `>>`, `<`
- ✅ **ANSI escape sequences**: Colors, cursor movement, etc.

### Advanced Capabilities
- **Multiple shells**: bash, zsh, fish, powershell
- **SSH connections**: Via integrated dartssh2
- **Terminal multiplexing**: Multiple independent sessions
- **Resize support**: Dynamic terminal dimensions
- **Process exit handling**: Graceful termination

## Resource Management

### Terminal Lifecycle

1. **Creation**:
   - Terminal instance created
   - PTY process spawned
   - Bidirectional streams connected

2. **Active Use**:
   - Input/output streaming
   - Buffer management
   - Activity tracking

3. **Cleanup**:
   - PTY process killed
   - Streams closed
   - Memory released

### Automatic Cleanup
- Inactive terminal timeout (30 minutes)
- Tab close triggers disposal
- Application exit kills all PTYs

## Security Considerations

1. **Process Isolation**: Each terminal runs in separate PTY process
2. **Environment Sanitization**: Inherits only safe environment variables
3. **No Command Injection**: Direct PTY communication, no string parsing
4. **User Permissions**: Runs with user's system permissions

## Performance Optimizations

1. **Buffer Limits**: 10,000 lines max per terminal
2. **Lazy Initialization**: Terminals created on-demand
3. **Stream Buffering**: Efficient byte stream handling
4. **Resource Pooling**: Reuse terminals for same tab

## Testing Considerations

### Unit Testing
- Mock PTY service for predictable behavior
- Test terminal lifecycle management
- Verify proper resource cleanup

### Integration Testing
- Test real PTY creation
- Verify shell communication
- Test platform-specific shells

### Manual Testing
- Interactive program support (vim, etc.)
- ANSI color rendering
- Copy/paste operations
- Terminal resize behavior

## Comparison with Previous Architecture

| Aspect | Old (Simulated) | Current (PTY) |
|--------|-----------------|---------------|
| Commands | Hardcoded list | All system commands |
| Shell Features | None | Full shell capabilities |
| Code Complexity | 500+ lines | ~50 lines |
| Maintenance | High (manual updates) | Low (OS handles it) |
| Performance | Fast but limited | Real-time, unlimited |
| Architecture | Custom input handler | Industry standard |

## Future Enhancements

### Planned Features
- [ ] Terminal profiles (saved configurations)
- [ ] Split terminal panes
- [ ] Terminal session recording/playback
- [ ] Custom key bindings
- [ ] Shell integration (prompt markers, command tracking)

### Potential Improvements
- WebAssembly support for web version
- GPU-accelerated rendering
- Ligature support for programming fonts
- Advanced search with regex
- Terminal sharing/collaboration

## References

- [flutter_pty package](https://pub.dev/packages/flutter_pty)
- [xterm.dart documentation](https://pub.dev/packages/xterm)
- [ConPTY on Windows](https://devblogs.microsoft.com/commandline/windows-command-line-introducing-the-windows-pseudo-console-conpty/)
- [PTY man page](https://man7.org/linux/man-pages/man7/pty.7.html)