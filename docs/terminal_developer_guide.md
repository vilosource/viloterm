# Terminal Developer Guide

This guide helps developers understand, extend, and troubleshoot the terminal functionality in ViloTerm.

## Quick Start

### Creating a Terminal Tab

```dart
// Simple terminal creation
final provider = TerminalContentProvider();
await provider.initialize();
final tab = await provider.createNewTerminalTab();

// Terminal will automatically spawn when displayed
final widget = provider.buildContent(context, tab);
```

### Accessing Terminal Instance

```dart
// Get existing terminal for a tab
final terminal = await provider.getOrCreateTerminal(tab);

// Write to terminal programmatically
terminal.write('Hello from ViloTerm!\r\n');

// Read terminal buffer
final buffer = provider._terminalBuffers[tab.id];
```

## Common Development Tasks

### 1. Adding Custom Terminal Commands (Pre-processing)

While the PTY handles real commands, you can intercept special commands:

```dart
// In terminal_content_provider.dart, modify getOrCreateTerminal:
terminal.onOutput = (data) {
  // Check for special commands before sending to PTY
  if (data.trim() == 'viloterm:version') {
    terminal.write('ViloTerm v1.0.0\r\n');
    return; // Don't send to PTY
  }
  
  // Normal PTY processing
  pty.write(const Utf8Encoder().convert(data));
};
```

### 2. Customizing Terminal Theme

Create new themes or modify existing ones:

```dart
TerminalTheme getCustomTheme() {
  return const TerminalTheme(
    cursor: Color(0xFF00FF00),        // Green cursor
    selection: Color(0x80808080),     
    foreground: Color(0xFF00FF00),    // Green text
    background: Color(0xFF000000),    // Black background
    // ... all color definitions required
    black: Color(0xFF000000),
    white: Color(0xFFFFFFFF),
    red: Color(0xFFFF0000),
    // ... etc
    brightBlack: Color(0xFF808080),
    // ... all bright colors
    searchHitBackground: Color(0xFF404040),
    searchHitBackgroundCurrent: Color(0xFF606060),
    searchHitForeground: Color(0xFFFFFFFF),
  );
}
```

### 3. Adding Terminal Profiles

Implement saved configurations:

```dart
class TerminalProfile {
  final String name;
  final String shell;
  final Map<String, String> environment;
  final double fontSize;
  final String fontFamily;
  final TerminalTheme theme;
  
  TerminalProfile({
    required this.name,
    required this.shell,
    this.environment = const {},
    this.fontSize = 12.0,
    this.fontFamily = 'monospace',
    required this.theme,
  });
  
  // Create PTY with profile
  Pty createPty() {
    return Pty.start(
      shell,
      environment: {...Platform.environment, ...environment},
    );
  }
}
```

### 4. Implementing Split Terminals

Support multiple terminals in one view:

```dart
class SplitTerminalWidget extends StatefulWidget {
  final List<TabModel> tabs;
  final TerminalContentProvider provider;
  
  @override
  Widget build(BuildContext context) {
    return MultiSplitView(
      children: tabs.map((tab) => 
        provider.buildContent(context, tab)
      ).toList(),
    );
  }
}
```

### 5. Terminal Session Recording

Capture terminal sessions for playback:

```dart
class TerminalRecorder {
  final List<RecordedEvent> events = [];
  final Stopwatch stopwatch = Stopwatch();
  
  void startRecording(Terminal terminal) {
    stopwatch.start();
    
    // Record output
    terminal.onOutput = (data) {
      events.add(RecordedEvent(
        timestamp: stopwatch.elapsed,
        type: EventType.output,
        data: data,
      ));
      
      // Still send to PTY
      pty.write(const Utf8Encoder().convert(data));
    };
    
    // Record input from PTY
    pty.output.listen((data) {
      events.add(RecordedEvent(
        timestamp: stopwatch.elapsed,
        type: EventType.input,
        data: String.fromCharCodes(data),
      ));
      
      terminal.write(String.fromCharCodes(data));
    });
  }
  
  void stopRecording() {
    stopwatch.stop();
    // Save events to file
  }
}
```

### 6. Custom Key Bindings

Override default terminal key handling:

```dart
class CustomKeyHandler {
  String? handleKey(TerminalKeyboardEvent event) {
    // Custom shortcuts
    if (event.ctrl && event.shift) {
      switch (event.key) {
        case TerminalKey.keyT:
          // Ctrl+Shift+T: New terminal
          createNewTerminalTab();
          return ''; // Consume event
        case TerminalKey.keyW:
          // Ctrl+Shift+W: Close terminal
          closeCurrentTab();
          return ''; // Consume event
      }
    }
    
    // Let terminal handle normally
    return null;
  }
}
```

## Testing Terminal Features

### Unit Testing with Mock PTY

```dart
// test/terminal_provider_test.dart
import 'package:mockito/mockito.dart';
import 'package:flutter_test/flutter_test.dart';

class MockPty extends Mock implements Pty {}

void main() {
  test('Terminal creation with mock PTY', () async {
    final mockPty = MockPty();
    final streamController = StreamController<Uint8List>();
    
    when(mockPty.output).thenAnswer((_) => streamController.stream);
    when(mockPty.write(any)).thenReturn(null);
    
    // Test terminal creation
    final provider = TerminalContentProvider();
    // Inject mock PTY for testing
    
    final tab = await provider.createNewTerminalTab();
    final terminal = await provider.getOrCreateTerminal(tab);
    
    expect(terminal, isNotNull);
  });
}
```

### Integration Testing

```dart
// test/integration/terminal_integration_test.dart
void main() {
  testWidgets('Real terminal command execution', (tester) async {
    final provider = TerminalContentProvider();
    await provider.initialize();
    
    final tab = await provider.createNewTerminalTab();
    final terminal = await provider.getOrCreateTerminal(tab);
    
    // Send echo command
    terminal.write('echo "test"\r\n');
    
    // Wait for output
    await Future.delayed(Duration(seconds: 1));
    
    // Check buffer contains output
    final buffer = provider._terminalBuffers[tab.id];
    expect(buffer, contains('test'));
  });
}
```

## Troubleshooting Common Issues

### Terminal Not Accepting Input

**Symptoms**: Keyboard input not reaching terminal

**Checks**:
1. Verify PTY is created: `_ptyInstances[tab.id] != null`
2. Check terminal.onOutput is connected to PTY
3. Ensure TerminalView has `readOnly: false`
4. Verify `hardwareKeyboardOnly: true` for desktop

**Debug code**:
```dart
// Add logging to trace input
terminal.onOutput = (data) {
  print('Terminal output: $data'); // Debug log
  pty.write(const Utf8Encoder().convert(data));
};
```

### Terminal Output Not Displaying

**Symptoms**: Commands execute but no output shown

**Checks**:
1. Verify PTY output stream is connected
2. Check terminal.write() is being called
3. Ensure Terminal widget is properly rendered

**Debug code**:
```dart
pty.output.listen((data) {
  final text = String.fromCharCodes(data);
  print('PTY output: $text'); // Debug log
  terminal.write(text);
});
```

### PTY Process Won't Start

**Symptoms**: Terminal shows no prompt, PTY creation fails

**Common causes**:
- Invalid shell path
- Missing shell executable
- Permission issues

**Debug code**:
```dart
try {
  final pty = PTYService.createLocalTerminal();
  print('PTY created with PID: ${pty.pid}');
} catch (e) {
  print('PTY creation failed: $e');
  // Fallback to alternative shell
}
```

### Memory Leaks with Multiple Terminals

**Symptoms**: Memory usage grows with each terminal

**Solution**: Ensure proper cleanup
```dart
Future<void> disposeTerminal(String tabId) async {
  // Kill PTY process
  _ptyInstances[tabId]?.kill();
  
  // Clear references
  _ptyInstances.remove(tabId);
  _terminals.remove(tabId);
  _terminalBuffers.remove(tabId);
  _lastActivityTime.remove(tabId);
  
  // Force garbage collection hint
  await Future.delayed(Duration.zero);
}
```

## Platform-Specific Considerations

### Linux Development

```dart
// Linux-specific shell features
if (Platform.isLinux) {
  // Enable 256 color support
  environment['TERM'] = 'xterm-256color';
  
  // Set locale for UTF-8
  environment['LC_ALL'] = 'en_US.UTF-8';
}
```

### Windows Development

```dart
// Windows-specific handling
if (Platform.isWindows) {
  // Enable ANSI colors in Windows console
  environment['CLICOLOR_FORCE'] = '1';
  
  // Use Windows paths
  final shell = 'powershell.exe';
  
  // Handle Windows line endings
  data = data.replaceAll('\r\n', '\n');
}
```

### macOS Development

```dart
// macOS-specific features
if (Platform.isMacOS) {
  // Use native shell from user preferences
  final shell = Platform.environment['SHELL'] ?? '/bin/zsh';
  
  // Enable macOS terminal features
  environment['TERM_PROGRAM'] = 'ViloTerm';
}
```

## Performance Optimization

### Buffer Management

```dart
// Implement circular buffer for large outputs
class CircularBuffer {
  final int maxLines;
  final List<String> lines = [];
  
  void addLine(String line) {
    lines.add(line);
    if (lines.length > maxLines) {
      lines.removeAt(0); // Remove oldest
    }
  }
}
```

### Lazy Loading

```dart
// Only create PTY when terminal is visible
class LazyTerminal {
  Pty? _pty;
  
  Future<Pty> get pty async {
    _pty ??= PTYService.createLocalTerminal();
    return _pty!;
  }
}
```

### Stream Throttling

```dart
// Throttle high-frequency output
Stream<String> throttledOutput(Stream<List<int>> input) {
  return input
    .map((data) => String.fromCharCodes(data))
    .throttleTime(Duration(milliseconds: 16)); // 60fps max
}
```

## Advanced Features

### SSH Integration

```dart
// Use dartssh2 for SSH connections
import 'package:dartssh2/dartssh2.dart';

Future<SSHClient> connectSSH(String host, String username) async {
  final client = SSHClient(
    await SSHSocket.connect(host, 22),
    username: username,
    onPasswordRequest: () => 'password', // Use key auth in production
  );
  
  await client.authenticated;
  final session = await client.execute('bash');
  
  // Bridge SSH session to terminal
  session.stdout.listen((data) {
    terminal.write(String.fromCharCodes(data));
  });
  
  terminal.onOutput = (data) {
    session.stdin.add(utf8.encode(data));
  };
  
  return client;
}
```

### Terminal Multiplexing

```dart
// Manage multiple terminal sessions
class TerminalMultiplexer {
  final Map<String, Terminal> terminals = {};
  final Map<String, Pty> ptyInstances = {};
  
  void switchTo(String sessionId) {
    // Update active terminal in UI
    currentTerminal = terminals[sessionId];
  }
  
  void broadcast(String message) {
    // Send to all terminals
    terminals.values.forEach((term) {
      term.write(message);
    });
  }
}
```

## Best Practices

1. **Always clean up PTY processes** when terminals are closed
2. **Use UTF-8 encoding** for all text operations
3. **Handle process exit codes** gracefully
4. **Implement activity timeouts** to free resources
5. **Test on all target platforms** (Linux, Windows, macOS)
6. **Mock PTY in unit tests** for predictable behavior
7. **Log PTY lifecycle events** for debugging
8. **Respect system shell preferences** (`$SHELL` variable)
9. **Handle terminal resize events** properly
10. **Implement proper error recovery** for PTY failures

## Resources

- [PTY Programming Guide](https://www.gnu.org/software/libc/manual/html_node/Pseudo_002dTerminals.html)
- [ANSI Escape Sequences](https://en.wikipedia.org/wiki/ANSI_escape_code)
- [Terminal Emulator Design](https://poor.dev/blog/terminal-anatomy/)
- [xterm.js Architecture](https://xtermjs.org/docs/guides/architecture/)
- [Flutter Desktop Best Practices](https://flutter.dev/desktop)