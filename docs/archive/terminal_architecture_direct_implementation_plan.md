# Terminal Architecture Direct Implementation Plan

> **🎉 COMPLETED**: This plan was successfully implemented on September 3, 2025. The PTY-based terminal architecture is now fully operational. This document is archived for historical reference.

## Executive Summary

Direct refactoring plan to replace the simulated terminal with a proper PTY-based implementation. No backward compatibility needed - we're going straight to the correct architecture.

**Status: ✅ COMPLETED** - All goals achieved in single implementation session.

## Simplified Approach

Since we're early in development, we can:
- ✅ Delete all simulated terminal code immediately
- ✅ Implement PTY directly without feature flags
- ✅ Make breaking changes without migration paths
- ✅ Simplify the architecture from the start

## Implementation Phases (3 Weeks Total)

### Week 1: Rip and Replace

#### Day 1-2: Remove Old Code
**Delete immediately:**
```
lib/core/terminal/simulated_input_handler.dart  ❌ DELETE
lib/core/terminal/terminal_buffer_manager.dart  ❌ DELETE (if not needed)
lib/core/terminal/ansi_parser.dart             ❌ DELETE (xterm handles this)
```

**Simplify:**
- Remove all command processing logic from `terminal_content_provider.dart`
- Remove manual input handling
- Strip down to bare Terminal creation

#### Day 3-5: Add PTY Support

**1. Add dependencies to `pubspec.yaml`:**
```yaml
dependencies:
  flutter_pty: ^0.4.0  # For real terminal support
  dartssh2: ^2.9.0     # For SSH support (can add later)
```

**2. Create simple PTY service:**
```dart
// lib/services/pty_service.dart
import 'dart:io';
import 'package:flutter_pty/flutter_pty.dart';

class PTYService {
  static Pty createLocalTerminal() {
    final shell = _getDefaultShell();
    return Pty.start(shell, environment: Platform.environment);
  }
  
  static String _getDefaultShell() {
    if (Platform.isWindows) {
      // Try PowerShell first, fall back to cmd
      return File('C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe').existsSync() 
        ? 'powershell.exe' 
        : 'cmd.exe';
    }
    return Platform.environment['SHELL'] ?? '/bin/bash';
  }
}
```

### Week 2: Core Implementation

#### New Terminal Provider (Complete Replacement)

```dart
// lib/providers/terminal_content_provider.dart (REWRITE)
import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import 'package:flutter_pty/flutter_pty.dart';
import '../services/pty_service.dart';

class TerminalContentProvider extends ContentProvider {
  final Map<String, Terminal> _terminals = {};
  final Map<String, Pty> _ptyInstances = {};
  
  @override
  Future<Terminal> getOrCreateTerminal(TabModel tab) async {
    if (!_terminals.containsKey(tab.id)) {
      // Create terminal
      final terminal = Terminal(maxLines: 10000);
      
      // Create PTY
      final pty = PTYService.createLocalTerminal();
      
      // Connect them - that's it!
      terminal.onOutput = (data) {
        pty.write(const Utf8Encoder().convert(data));
      };
      
      pty.output.listen((data) {
        terminal.write(String.fromCharCodes(data));
      });
      
      // Handle PTY exit
      pty.exitCode.then((code) {
        terminal.write('\r\n[Process exited with code $code]\r\n');
        tab.metadata['exited'] = true;
      });
      
      _terminals[tab.id] = terminal;
      _ptyInstances[tab.id] = pty;
    }
    
    return _terminals[tab.id]!;
  }
  
  @override
  Future<void> disposeTerminal(String tabId) async {
    _ptyInstances[tabId]?.kill();
    _ptyInstances.remove(tabId);
    _terminals.remove(tabId);
  }
  
  // Terminal resize support
  void resizeTerminal(String tabId, int rows, int cols) {
    _ptyInstances[tabId]?.resize(rows, cols);
  }
}
```

#### Update Enhanced Terminal Widget

```dart
// lib/widgets/enhanced_terminal_widget.dart (SIMPLIFY)
class EnhancedTerminalWidget extends StatefulWidget {
  // ... existing code ...
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildToolbar(theme),  // Keep existing toolbar
        Expanded(
          child: _isInitialized && _terminal != null
              ? TerminalView(
                  _terminal!,
                  theme: _buildTerminalTheme(isDark),
                  textStyle: TerminalStyle(
                    fontSize: _configuration.fontSize.toDouble(),
                    fontFamily: _configuration.fontFamily,
                    height: _configuration.lineHeight,
                  ),
                  cursorType: _mapCursorStyle(_configuration.cursorStyle),
                  autofocus: true,
                  readOnly: false,
                  hardwareKeyboardOnly: true,
                  // NO custom input handler needed!
                  onSecondaryTapDown: (details, offset) {
                    _showContextMenu(details.globalPosition);
                  },
                )
              : _buildLoadingIndicator(),
        ),
      ],
    );
  }
}
```

### Week 3: Polish and Features

#### Day 1-2: Terminal Profiles

```dart
// lib/models/terminal_profile.dart
class TerminalProfile {
  final String name;
  final String shell;
  final Map<String, String> environment;
  final String workingDirectory;
  
  static List<TerminalProfile> getAvailableProfiles() {
    final profiles = <TerminalProfile>[];
    
    if (Platform.isWindows) {
      profiles.addAll([
        TerminalProfile(name: 'PowerShell', shell: 'powershell.exe'),
        TerminalProfile(name: 'Command Prompt', shell: 'cmd.exe'),
        if (File('C:\\Windows\\System32\\wsl.exe').existsSync())
          TerminalProfile(name: 'WSL', shell: 'wsl.exe'),
      ]);
    } else {
      profiles.addAll([
        if (File('/bin/bash').existsSync())
          TerminalProfile(name: 'Bash', shell: '/bin/bash'),
        if (File('/bin/zsh').existsSync())
          TerminalProfile(name: 'Zsh', shell: '/bin/zsh'),
        if (File('/usr/bin/fish').existsSync())
          TerminalProfile(name: 'Fish', shell: '/usr/bin/fish'),
      ]);
    }
    
    return profiles;
  }
}
```

#### Day 3-4: SSH Support (Optional - Can defer)

```dart
// lib/services/ssh_service.dart
import 'package:dartssh2/dartssh2.dart';

class SSHService {
  static Future<SSHClient> connect({
    required String host,
    required int port,
    required String username,
    required String password,
  }) async {
    final socket = await SSHSocket.connect(host, port);
    return SSHClient(
      socket,
      username: username,
      onPasswordRequest: () => password,
    );
  }
}

// In terminal_content_provider.dart, add SSH terminal creation:
Future<Terminal> createSSHTerminal(TabModel tab) async {
  final terminal = Terminal(maxLines: 10000);
  final client = await SSHService.connect(/* params from tab.metadata */);
  final session = await client.shell();
  
  // Connect terminal to SSH
  terminal.onOutput = (data) {
    session.stdin.add(utf8.encode(data));
  };
  
  session.stdout.listen((data) {
    terminal.write(String.fromCharCodes(data));
  });
  
  return terminal;
}
```

#### Day 5: Testing & Cleanup

**Test critical functionality:**
1. Basic commands: `ls`, `cd`, `pwd`, `echo`
2. Interactive programs: `vim`, `nano`, `top`
3. Process management: Ctrl+C, Ctrl+Z
4. Environment variables
5. Terminal colors and escape sequences

## Immediate Actions Checklist

### Step 1: Clean House (Day 1)
- [ ] Delete `simulated_input_handler.dart`
- [ ] Delete command processing from terminal provider
- [ ] Remove all manual keyboard handling
- [ ] Delete unused terminal utilities

### Step 2: Add PTY (Day 2-3)
- [ ] Add `flutter_pty` to pubspec.yaml
- [ ] Create `pty_service.dart`
- [ ] Test PTY creation on current platform

### Step 3: Wire It Up (Day 4-5)
- [ ] Rewrite terminal provider with PTY
- [ ] Connect Terminal ↔ PTY
- [ ] Test basic functionality

### Step 4: Ship It (Week 2)
- [ ] Add terminal profiles
- [ ] Handle PTY lifecycle (exit, restart)
- [ ] Add resize support
- [ ] Basic error handling

## What We're NOT Doing

❌ **No backward compatibility**
❌ **No feature flags**
❌ **No migration paths**
❌ **No simulated fallback**
❌ **No gradual rollout**

## Benefits of Direct Approach

1. **Cleaner codebase** - No legacy code to maintain
2. **Faster implementation** - 3 weeks instead of 8
3. **Less complexity** - Single code path
4. **Better performance** - No abstraction layers
5. **Easier debugging** - Straightforward architecture

## Simple Architecture

```
User Types → TerminalView → Terminal → PTY → Real Shell
```

That's it. No custom handlers, no command processing, no simulation.

## Platform-Specific Considerations

### Linux
- Default shell: `$SHELL` or `/bin/bash`
- No special handling needed

### macOS  
- Default shell: `$SHELL` or `/bin/zsh`
- May need entitlements for app distribution

### Windows
- Default shell: PowerShell or cmd.exe
- Consider WSL integration
- Handle path differences

## Minimal Dependencies

```yaml
dependencies:
  xterm: ^4.0.0        # Already have
  flutter_pty: ^0.4.0  # Add this
  dartssh2: ^2.9.0     # Optional, for SSH
```

## Success Criteria

✅ Can run `git status` and see real output
✅ Can run `npm install` and see packages installing
✅ Can use `vim` or `nano` to edit files
✅ Can SSH to remote servers (Phase 2)
✅ All without writing a single command handler

## Common Issues & Solutions

| Issue | Solution |
|-------|----------|
| PTY not found on Windows | Check if PowerShell/cmd exists, provide selector |
| Permission denied on macOS | Add entitlements for terminal access |
| Terminal not responding | Check PTY process status, restart if needed |
| Escape sequences showing | xterm handles this, check Terminal config |

## Code to Delete

Everything in:
- `/lib/core/terminal/simulated_input_handler.dart`
- Command processing in `terminal_content_provider.dart`
- Manual keyboard handling in any widget
- Fake command implementations

## Final Architecture

```
lib/
  providers/
    terminal_content_provider.dart  # Simplified, just Terminal ↔ PTY
  services/
    pty_service.dart                 # PTY creation and management
    ssh_service.dart                 # SSH connections (optional)
  widgets/
    enhanced_terminal_widget.dart    # UI only, no input handling
  models/
    terminal_profile.dart            # Shell configurations
```

## Timeline

**Week 1**: Delete old code, implement PTY
**Week 2**: Polish, test, add profiles
**Week 3**: Bug fixes, optimization, SSH (optional)

## Conclusion

This direct approach eliminates months of technical debt by going straight to the correct architecture. No compatibility baggage, no complex migration - just a clean, proper terminal implementation that can run real commands from day one.

The simulated terminal served its purpose for initial development, but now we can replace it entirely with the real thing in just 3 weeks.

---

*Document created: January 2025*  
*Timeline: 3 weeks*  
*Complexity: Low*  
*Risk: Minimal (early stage project)*