# Terminal Architecture Implementation Plan

> **📋 OBSOLETE**: This 8-week phased implementation plan was superseded by the direct implementation approach. The terminal migration was completed in a single session on September 3, 2025. This document is archived for historical reference.

## Executive Summary

This document outlines the implementation plan to refactor ViloTerm's terminal from a simulated approach to a real PTY-based terminal emulator, based on findings from our architecture analysis.

**Status: ❌ SUPERSEDED** - Replaced by direct implementation approach that achieved all goals immediately.

## Goals

### Primary Goals
1. Replace simulated terminal with real PTY backend
2. Enable execution of actual system commands
3. Align with xterm.dart library design patterns
4. Support multiple shells (bash, zsh, powershell, cmd)

### Secondary Goals
1. Maintain backward compatibility during transition
2. Add SSH support for remote terminals
3. Improve terminal performance
4. Reduce code complexity

## Implementation Phases

### Phase 0: Preparation & Research (Week 1)

#### Tasks
- [ ] Evaluate PTY packages:
  - `flutter_pty` (newer, experimental)
  - `pty` (older, stable)
- [ ] Test PTY on all target platforms (Linux, Windows, macOS)
- [ ] Research platform-specific shell defaults
- [ ] Set up test environment with different shells
- [ ] Create feature flag system for gradual rollout

#### Deliverables
- Technical evaluation document
- Platform compatibility matrix
- Feature flag infrastructure

### Phase 1: PTY Backend Implementation (Week 2-3)

#### 1.1 Add Dependencies
```yaml
dependencies:
  flutter_pty: ^0.4.0  # or latest version
  # OR
  pty: ^0.3.0  # alternative option
```

#### 1.2 Create PTY Service Layer
```
lib/
  services/
    pty/
      pty_service.dart          # Main PTY service
      pty_backend.dart          # PTY backend interface
      local_pty_backend.dart    # Local shell implementation
      ssh_backend.dart          # SSH implementation (Phase 3)
      models/
        pty_config.dart         # PTY configuration
        shell_profile.dart      # Shell profiles
```

#### 1.3 Implement PTYService

```dart
// lib/services/pty/pty_service.dart
abstract class PTYBackend {
  Stream<Uint8List> get output;
  void write(String data);
  void resize(int rows, int cols);
  void dispose();
}

class LocalPTYBackend implements PTYBackend {
  final Pty _pty;
  
  LocalPTYBackend({required String shell}) {
    _pty = Pty.start(shell);
  }
  
  @override
  Stream<Uint8List> get output => _pty.output;
  
  @override
  void write(String data) => _pty.write(data);
  
  @override
  void resize(int rows, int cols) => _pty.resize(rows, cols);
  
  @override
  void dispose() => _pty.kill();
}
```

#### 1.4 Shell Detection & Configuration

```dart
// lib/services/pty/shell_detector.dart
class ShellDetector {
  static String getDefaultShell() {
    if (Platform.isWindows) {
      return _getWindowsShell();
    } else if (Platform.isMacOS) {
      return _getMacOSShell();
    } else if (Platform.isLinux) {
      return _getLinuxShell();
    }
    throw UnsupportedError('Platform not supported');
  }
  
  static String _getWindowsShell() {
    // Check for PowerShell Core, PowerShell, then cmd
    if (File('C:\\Program Files\\PowerShell\\7\\pwsh.exe').existsSync()) {
      return 'C:\\Program Files\\PowerShell\\7\\pwsh.exe';
    }
    return 'powershell.exe';  // or 'cmd.exe'
  }
  
  static String _getLinuxShell() {
    // Read from SHELL environment variable or /etc/passwd
    final shell = Platform.environment['SHELL'];
    return shell ?? '/bin/bash';
  }
  
  static String _getMacOSShell() {
    // Default to zsh on modern macOS
    final shell = Platform.environment['SHELL'];
    return shell ?? '/bin/zsh';
  }
}
```

### Phase 2: Terminal Provider Refactoring (Week 3-4)

#### 2.1 Update Terminal Content Provider

```dart
// lib/providers/terminal_content_provider_v2.dart
class TerminalContentProviderV2 extends ContentProvider {
  final Map<String, PTYBackend> _ptyBackends = {};
  final Map<String, Terminal> _terminals = {};
  
  Future<Terminal> getOrCreateTerminal(TabModel tab) async {
    if (!_terminals.containsKey(tab.id)) {
      final terminal = Terminal(maxLines: 10000);
      
      if (FEATURE_FLAGS.usePTY) {
        // New PTY implementation
        final pty = await _createPTYBackend(tab);
        _ptyBackends[tab.id] = pty;
        
        // Connect terminal to PTY
        terminal.onOutput = (data) {
          pty.write(data);
        };
        
        pty.output.listen((data) {
          terminal.write(String.fromCharCodes(data));
        });
      } else {
        // Legacy simulated terminal (to be removed)
        _setupSimulatedTerminal(terminal, tab);
      }
      
      _terminals[tab.id] = terminal;
    }
    
    return _terminals[tab.id]!;
  }
  
  Future<PTYBackend> _createPTYBackend(TabModel tab) async {
    final config = tab.metadata['pty_config'] as PTYConfig?;
    
    if (tab.metadata['type'] == 'ssh') {
      // SSH backend (Phase 3)
      return SSHBackend(config: config!);
    } else {
      // Local PTY backend
      final shell = config?.shell ?? ShellDetector.getDefaultShell();
      return LocalPTYBackend(shell: shell);
    }
  }
}
```

#### 2.2 Remove SimulatedTerminalInputHandler

- [ ] Create deprecation notice
- [ ] Move to legacy folder during transition
- [ ] Schedule for removal after validation

### Phase 3: SSH Integration (Week 4-5)

#### 3.1 Add SSH Dependencies
```yaml
dependencies:
  dartssh2: ^2.9.0  # or latest version
```

#### 3.2 Implement SSH Backend

```dart
// lib/services/pty/ssh_backend.dart
class SSHBackend implements PTYBackend {
  final SSHClient _client;
  final SSHSession _session;
  StreamController<Uint8List> _outputController;
  
  SSHBackend({
    required String host,
    required int port,
    required String username,
    required String password,
  }) {
    _connect(host, port, username, password);
  }
  
  Future<void> _connect(String host, int port, String username, String password) async {
    _client = SSHClient(
      await SSHSocket.connect(host, port),
      username: username,
      onPasswordRequest: () => password,
    );
    
    _session = await _client.shell();
    _outputController = StreamController<Uint8List>.broadcast();
    
    _session.stdout.listen((data) {
      _outputController.add(data);
    });
    
    _session.stderr.listen((data) {
      _outputController.add(data);
    });
  }
  
  @override
  Stream<Uint8List> get output => _outputController.stream;
  
  @override
  void write(String data) {
    _session.stdin.add(utf8.encode(data));
  }
  
  @override
  void resize(int rows, int cols) {
    _session.resizeTerminal(cols, rows);
  }
  
  @override
  void dispose() {
    _session.close();
    _client.close();
    _outputController.close();
  }
}
```

### Phase 4: Terminal Features & UI (Week 5-6)

#### 4.1 Terminal Profiles

```dart
// lib/models/terminal_profile.dart
class TerminalProfile {
  final String id;
  final String name;
  final String shell;
  final Map<String, String> environment;
  final String workingDirectory;
  final String icon;
  final Color color;
  
  const TerminalProfile({
    required this.id,
    required this.name,
    required this.shell,
    this.environment = const {},
    this.workingDirectory = '~',
    this.icon = 'terminal',
    this.color = Colors.blue,
  });
  
  // Predefined profiles
  static final List<TerminalProfile> defaults = [
    TerminalProfile(
      id: 'bash',
      name: 'Bash',
      shell: '/bin/bash',
    ),
    TerminalProfile(
      id: 'zsh',
      name: 'Zsh',
      shell: '/bin/zsh',
    ),
    TerminalProfile(
      id: 'powershell',
      name: 'PowerShell',
      shell: 'pwsh.exe',
    ),
  ];
}
```

#### 4.2 Terminal Configuration UI

```dart
// lib/widgets/terminal_profile_selector.dart
class TerminalProfileSelector extends StatelessWidget {
  final Function(TerminalProfile) onProfileSelected;
  
  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<TerminalProfile>(
      icon: Icon(Icons.arrow_drop_down),
      onSelected: onProfileSelected,
      itemBuilder: (context) => TerminalProfile.defaults.map((profile) {
        return PopupMenuItem(
          value: profile,
          child: Row(
            children: [
              Icon(profile.icon, color: profile.color),
              SizedBox(width: 8),
              Text(profile.name),
            ],
          ),
        );
      }).toList(),
    );
  }
}
```

### Phase 5: Testing & Validation (Week 6-7)

#### 5.1 Unit Tests

```dart
// test/services/pty/pty_service_test.dart
void main() {
  group('PTYService', () {
    test('should create local PTY backend', () async {
      final backend = LocalPTYBackend(shell: '/bin/bash');
      expect(backend, isNotNull);
      backend.dispose();
    });
    
    test('should handle input/output', () async {
      final backend = LocalPTYBackend(shell: '/bin/bash');
      final output = backend.output.first;
      
      backend.write('echo "test"\n');
      final result = await output;
      
      expect(String.fromCharCodes(result), contains('test'));
      backend.dispose();
    });
  });
}
```

#### 5.2 Integration Tests

- [ ] Test shell commands (ls, cd, echo)
- [ ] Test environment variables
- [ ] Test signal handling (Ctrl+C, Ctrl+Z)
- [ ] Test terminal resize
- [ ] Test ANSI escape sequences
- [ ] Test Unicode support

#### 5.3 Platform Testing Matrix

| Feature | Linux | macOS | Windows |
|---------|-------|-------|---------|
| Bash    | ✓     | ✓     | WSL     |
| Zsh     | ✓     | ✓     | WSL     |
| PowerShell | ✓  | ✓     | ✓       |
| CMD     | -     | -     | ✓       |
| SSH     | ✓     | ✓     | ✓       |

### Phase 6: Migration & Cleanup (Week 7-8)

#### 6.1 Migration Steps

1. **Enable PTY by default**
   ```dart
   FEATURE_FLAGS.usePTY = true;
   ```

2. **Monitor for issues**
   - Add telemetry for PTY errors
   - Provide fallback mechanism

3. **Remove legacy code**
   - Delete `SimulatedTerminalInputHandler`
   - Remove command processing logic
   - Clean up terminal provider

#### 6.2 Documentation Updates

- [ ] Update user documentation
- [ ] Create migration guide
- [ ] Update API documentation
- [ ] Add troubleshooting guide

### Phase 7: Advanced Features (Future)

#### Planned Enhancements

1. **Terminal Multiplexing**
   - Split panes
   - Synchronized input
   - Session management

2. **Advanced SSH Features**
   - SSH key authentication
   - SSH tunneling
   - SFTP integration

3. **Terminal Enhancements**
   - Search in scrollback
   - URL detection and clicking
   - Image support (iTerm2 protocol)
   - Ligature support

## Risk Mitigation

### Technical Risks

| Risk | Impact | Mitigation |
|------|--------|------------|
| PTY not working on some platforms | High | Maintain fallback to simulated terminal |
| Performance issues with PTY | Medium | Implement output buffering and throttling |
| Security issues with shell access | High | Implement sandboxing and permission system |
| Breaking changes for users | High | Feature flag and gradual rollout |

### Rollback Plan

1. Keep feature flag for quick disable
2. Maintain legacy code for 2 releases
3. Version terminal state for migration
4. Provide export/import for sessions

## Success Metrics

### Quantitative Metrics
- [ ] 100% of basic shell commands working
- [ ] <100ms latency for keystrokes
- [ ] <500ms for terminal startup
- [ ] 0 data loss during migration

### Qualitative Metrics
- [ ] User feedback positive
- [ ] Developer experience improved
- [ ] Code complexity reduced
- [ ] Maintenance burden decreased

## Timeline Summary

| Week | Phase | Deliverables |
|------|-------|-------------|
| 1 | Preparation | Technical evaluation, compatibility matrix |
| 2-3 | PTY Backend | PTY service layer, shell detection |
| 3-4 | Provider Refactoring | Updated terminal provider with PTY |
| 4-5 | SSH Integration | SSH backend, connection management |
| 5-6 | Features & UI | Terminal profiles, configuration UI |
| 6-7 | Testing | Unit tests, integration tests, platform testing |
| 7-8 | Migration | Enable PTY default, remove legacy code |

## Dependencies

### External Packages
```yaml
dependencies:
  flutter_pty: ^0.4.0     # PTY support
  dartssh2: ^2.9.0        # SSH support
  path: ^1.8.0            # Path manipulation
  process: ^4.2.0         # Process management
```

### Internal Dependencies
- Feature flag system
- Terminal state management
- Configuration system
- Error handling framework

## Team Requirements

### Development Team
- 1-2 Flutter developers
- 1 Platform specialist (Windows/Linux/macOS)
- 1 QA engineer

### Resources Needed
- Test devices for each platform
- Various shell environments for testing
- SSH test servers
- Performance monitoring tools

## Conclusion

This implementation plan provides a structured approach to refactoring ViloTerm from a simulated terminal to a real PTY-based terminal emulator. The phased approach ensures minimal disruption while delivering significant improvements in functionality and maintainability.

The migration will transform ViloTerm into a professional-grade terminal emulator capable of running real system commands, matching the capabilities of industry-standard terminal applications.

---

*Document created: January 2025*  
*Estimated timeline: 8 weeks*  
*Priority: High*  
*Status: Planning*