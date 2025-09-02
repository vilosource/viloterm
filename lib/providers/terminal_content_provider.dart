import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../core/content/content_provider.dart';
import '../core/content/content_capabilities.dart';
import '../core/content/models/search_models.dart';
import '../core/models/tab_model.dart';
import '../core/plugins/plugin.dart';
import '../widgets/terminal_content_widget.dart';

/// Provides terminal emulator functionality
/// 
/// This provider enables terminal emulation within ViloTerm, supporting
/// both local terminal sessions and SSH connections.
class TerminalContentProvider extends ContentProvider {
  final Map<String, Terminal> _terminals = {};
  final Map<String, List<String>> _commandHistory = {};
  final Map<String, int> _historyIndex = {};
  final Map<String, String> _terminalBuffers = {};
  final Map<String, DateTime> _lastActivityTime = {};
  
  bool _isInitialized = false;
  bool _isDisposed = false;
  double _fontSize = 12.0;
  
  static const int _maxHistorySize = 100;
  static const double _minFontSize = 8.0;
  static const double _maxFontSize = 24.0;
  static const Duration _inactivityTimeout = Duration(minutes: 30);

  @override
  String get providerId => 'terminal';

  @override
  String get displayName => 'Terminal';

  @override
  IconData get icon => Icons.terminal;

  // Plugin interface implementations
  @override
  String get id => providerId;

  @override
  String get name => displayName;

  @override
  String get version => '1.0.0';

  @override
  List<String> get dependencies => [];

  @override
  PluginMetadata get metadata => PluginMetadata(
    author: 'ViloTerm',
    description: 'Terminal emulator with SSH support',
    keywords: ['terminal', 'ssh', 'shell'],
  );

  @override
  Future<void> activate() async {
    if (!_isInitialized) {
      await initialize();
    }
  }

  @override
  Future<void> deactivate() async {
    // Pause terminal operations but don't dispose
  }

  @override
  List<String> get supportedFileExtensions => [];

  @override
  List<String> get supportedMimeTypes => [];

  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
        editable: true, // Can input commands
        saveable: false, // Terminal sessions not saveable
        reloadable: true, // Can restart terminal
        searchable: true, // Can search terminal output
        printable: false, // Terminal printing not supported
        hasContextMenu: true, // Has copy/paste menu
      );

  // Plugin interface  
  String get description => 'Provides terminal emulator functionality with SSH support';

  bool get isInitialized => _isInitialized;
  bool get isDisposed => _isDisposed;
  double get fontSize => _fontSize;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    
    // Dispose all terminals and clear resources
    _terminals.clear();
    _commandHistory.clear();
    _historyIndex.clear();
    _terminalBuffers.clear();
    _lastActivityTime.clear();
    
    _isDisposed = true;
  }

  @override
  bool canHandle(String path) {
    // Terminal provider doesn't handle files
    return false;
  }

  @override
  Future<TabModel> createTabForFile(String filePath) async {
    throw UnsupportedError('Terminal provider does not handle files');
  }

  /// Creates a new local terminal tab
  Future<TabModel> createNewTerminalTab() async {
    final id = 'term-${DateTime.now().millisecondsSinceEpoch}';
    return TabModel(
      id: id,
      title: 'Terminal ${_terminals.length + 1}',
      contentType: 'terminal',
      metadata: {
        'type': 'local',
      },
    );
  }

  /// Creates an SSH connection tab
  Future<TabModel> createSSHTab({
    required String host,
    required int port,
    required String username,
  }) async {
    final id = 'ssh-${DateTime.now().millisecondsSinceEpoch}';
    return TabModel(
      id: id,
      title: 'SSH: $username@$host',
      contentType: 'terminal',
      metadata: {
        'type': 'ssh',
        'host': host,
        'port': port,
        'username': username,
      },
    );
  }

  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    return TerminalContentWidget(
      tab: tab,
      provider: this,
    );
  }

  @override
  Future<void> saveContent(TabModel tab) async {
    // Terminal content is not saveable in the traditional sense
    // but we can save the session history or configuration
    tab.metadata['lastSaved'] = DateTime.now().toIso8601String();
  }

  @override
  Future<void> reloadContent(TabModel tab) async {
    await resetTerminal(tab);
    tab.metadata['reloaded'] = true;
  }

  /// Gets or creates a terminal instance for the given tab
  /// 
  /// Terminals are cached and reused to improve performance.
  /// Automatically tracks activity time for potential cleanup.
  Future<Terminal> getOrCreateTerminal(TabModel tab) async {
    // Check for inactive terminals and clean them up
    _cleanupInactiveTerminals();
    
    if (!_terminals.containsKey(tab.id)) {
      final terminal = Terminal(
        maxLines: 10000, // Limit buffer size for performance
      );
      
      _terminals[tab.id] = terminal;
      _commandHistory[tab.id] = [];
      _historyIndex[tab.id] = -1;
      _lastActivityTime[tab.id] = DateTime.now();
      
      // Set up terminal output listener to capture buffer
      terminal.onOutput = (data) {
        _terminalBuffers[tab.id] = (_terminalBuffers[tab.id] ?? '') + data;
        tab.metadata['buffer'] = _terminalBuffers[tab.id];
        _lastActivityTime[tab.id] = DateTime.now();
      };
      
      // Show welcome message for new terminals
      if (tab.metadata['type'] == 'local') {
        _showWelcomeMessage(terminal);
      }
    } else {
      _lastActivityTime[tab.id] = DateTime.now();
    }
    
    return _terminals[tab.id]!;
  }
  
  /// Cleans up terminals that have been inactive for too long
  void _cleanupInactiveTerminals() {
    final now = DateTime.now();
    final idsToRemove = <String>[];
    
    _lastActivityTime.forEach((id, lastActive) {
      if (now.difference(lastActive) > _inactivityTimeout) {
        idsToRemove.add(id);
      }
    });
    
    for (final id in idsToRemove) {
      disposeTerminal(id);
    }
  }

  bool hasTerminal(String tabId) {
    return _terminals.containsKey(tabId);
  }

  Future<void> disposeTerminal(String tabId) async {
    _terminals.remove(tabId);
    _commandHistory.remove(tabId);
    _historyIndex.remove(tabId);
    _terminalBuffers.remove(tabId);
    _lastActivityTime.remove(tabId);
  }

  // Terminal operations
  Future<void> writeToTerminal(TabModel tab, String text) async {
    final terminal = await getOrCreateTerminal(tab);
    terminal.write(text);
    tab.metadata['lastWrite'] = text;
  }

  Future<void> clearTerminal(TabModel tab) async {
    final terminal = await getOrCreateTerminal(tab);
    terminal.write('\x1b[2J\x1b[H'); // Clear screen and move cursor to home
    tab.metadata['cleared'] = true;
  }

  Future<void> resetTerminal(TabModel tab) async {
    final terminal = Terminal();
    _terminals[tab.id] = terminal;
    
    if (tab.metadata['type'] == 'local') {
      _showWelcomeMessage(terminal);
    }
    
    tab.metadata['reset'] = true;
  }

  void _showWelcomeMessage(Terminal terminal) {
    terminal.write('Welcome to ViloTerm Terminal\r\n');
    terminal.write('Local terminal simulation\r\n');
    terminal.write('\r\n');
    terminal.write('Available commands:\r\n');
    terminal.write('  help     - Show help message\r\n');
    terminal.write('  clear    - Clear terminal\r\n');
    terminal.write('  echo     - Echo text\r\n');
    terminal.write('  exit     - Close terminal\r\n');
    terminal.write('\r\n');
    terminal.write('viloterm@localhost:~\$ ');
  }

  /// Handles command input with improved command processing
  Future<void> handleCommand(TabModel tab, String? command) async {
    if (command == null || command.trim().isEmpty) return;
    
    final terminal = await getOrCreateTerminal(tab);
    final trimmedCommand = command.trim();
    
    // Add to history only if different from last command
    final history = _commandHistory[tab.id] ?? [];
    if (history.isEmpty || history.last != trimmedCommand) {
      history.add(trimmedCommand);
      
      // Limit history size
      if (history.length > _maxHistorySize) {
        history.removeAt(0);
      }
      
      _commandHistory[tab.id] = history;
    }
    
    _historyIndex[tab.id] = history.length;
    tab.metadata['lastCommand'] = trimmedCommand;
    
    // Process command
    terminal.write('\r\n');
    await _processCommand(terminal, trimmedCommand, tab);
    
    // Show prompt
    if (tab.metadata['type'] == 'ssh') {
      final username = tab.metadata['username'] ?? 'user';
      final host = tab.metadata['host'] ?? 'unknown';
      terminal.write('$username@$host:~\$ ');
    } else {
      terminal.write('viloterm@localhost:~\$ ');
    }
  }
  
  /// Processes individual commands with better command recognition
  Future<void> _processCommand(Terminal terminal, String command, TabModel tab) async {
    // Built-in command handling
    if (command == 'clear') {
      terminal.write('\x1b[2J\x1b[H'); // Clear screen and move cursor to home
      _terminalBuffers[tab.id] = '';
    } else if (command == 'help') {
      _showHelpMessage(terminal);
    } else if (command.startsWith('echo ')) {
      terminal.write('${command.substring(5)}\r\n');
    } else if (command == 'pwd') {
      final cwd = tab.metadata['cwd'] ?? '/home/user';
      terminal.write('$cwd\r\n');
    } else if (command == 'ls') {
      terminal.write('Documents  Downloads  Pictures  Projects\r\n');
    } else if (command == 'date') {
      terminal.write('${DateTime.now()}\r\n');
    } else if (command == 'whoami') {
      final username = tab.metadata['username'] ?? 'user';
      terminal.write('$username\r\n');
    } else if (command == 'exit') {
      terminal.write('Goodbye!\r\n');
      // Mark tab for closing
      tab.metadata['shouldClose'] = true;
    } else {
      terminal.write('$command: command not found\r\n');
      terminal.write('Type "help" for available commands\r\n');
    }
  }
  
  void _showHelpMessage(Terminal terminal) {
    terminal.write('Available commands:\r\n');
    terminal.write('  help     - Show this help message\r\n');
    terminal.write('  clear    - Clear terminal screen\r\n');
    terminal.write('  echo     - Echo text to terminal\r\n');
    terminal.write('  pwd      - Print working directory\r\n');
    terminal.write('  ls       - List directory contents\r\n');
    terminal.write('  date     - Show current date and time\r\n');
    terminal.write('  whoami   - Display current user\r\n');
    terminal.write('  exit     - Close terminal\r\n');
  }

  List<String> getCommandHistory(TabModel tab) {
    return List<String>.from(_commandHistory[tab.id] ?? []);
  }

  Future<String?> getPreviousCommand(TabModel tab) async {
    final history = _commandHistory[tab.id] ?? [];
    var index = _historyIndex[tab.id] ?? history.length;
    
    if (index > 0) {
      index--;
      _historyIndex[tab.id] = index;
      return history[index];
    }
    
    return null;
  }

  Future<String?> getNextCommand(TabModel tab) async {
    final history = _commandHistory[tab.id] ?? [];
    var index = _historyIndex[tab.id] ?? -1;
    
    if (index < history.length - 1) {
      index++;
      _historyIndex[tab.id] = index;
      return history[index];
    }
    
    return null;
  }

  /// Validates SSH connection parameters
  bool validateSSHConnection({
    required String host,
    required int port,
    required String username,
  }) {
    // Validate host
    if (host.isEmpty) return false;
    
    // Basic hostname/IP validation
    final hostRegex = RegExp(
      r'^([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)*[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?$|'
      r'^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$',
    );
    if (!hostRegex.hasMatch(host)) return false;
    
    // Validate port
    if (port <= 0 || port > 65535) return false;
    
    // Validate username
    if (username.isEmpty || username.length > 32) return false;
    
    return true;
  }

  Future<void> connectSSH(TabModel tab) async {
    tab.metadata['connectionStatus'] = 'connecting';
    
    // Simulate connection (in real implementation, would use SSH library)
    await Future.delayed(const Duration(seconds: 1));
    
    // For demo, randomly succeed or fail
    final success = DateTime.now().millisecondsSinceEpoch % 2 == 0;
    tab.metadata['connectionStatus'] = success ? 'connected' : 'failed';
    
    if (success) {
      final terminal = await getOrCreateTerminal(tab);
      terminal.write('Connected to ${tab.metadata['host']}\r\n');
      terminal.write('${tab.metadata['username']}@${tab.metadata['host']}:~\$ ');
    }
  }

  Future<void> disconnectSSH(TabModel tab) async {
    tab.metadata['connectionStatus'] = 'disconnected';
    
    final terminal = await getOrCreateTerminal(tab);
    terminal.write('\r\nConnection closed.\r\n');
  }

  // Clipboard operations
  Future<String> copyTerminalContent(TabModel tab) async {
    return _terminalBuffers[tab.id] ?? tab.metadata['buffer'] ?? '';
  }

  Future<void> pasteToTerminal(TabModel tab, String text) async {
    final terminal = await getOrCreateTerminal(tab);
    terminal.write(text);
    tab.metadata['lastPaste'] = text;
  }

  Future<String> copySelection(TabModel tab) async {
    return tab.metadata['selection'] ?? '';
  }

  // Search functionality
  @override
  bool get supportsSearch => true;

  @override
  Future<List<SearchResult>> search(
    TabModel tab,
    String query,
    SearchOptions options,
  ) async {
    final buffer = tab.metadata['buffer'] as String? ?? '';
    if (buffer.isEmpty) return [];

    final results = <SearchResult>[];
    final searchQuery = options.caseSensitive ? query : query.toLowerCase();
    final searchBuffer = options.caseSensitive ? buffer : buffer.toLowerCase();

    int index = 0;
    while (index < searchBuffer.length) {
      final foundIndex = searchBuffer.indexOf(searchQuery, index);
      if (foundIndex == -1) break;

      // Extract line containing match
      final lineStart = buffer.lastIndexOf('\n', foundIndex) + 1;
      final lineEnd = buffer.indexOf('\n', foundIndex);
      final line = buffer.substring(
        lineStart,
        lineEnd == -1 ? buffer.length : lineEnd,
      );

      results.add(SearchResult(
        filePath: tab.title,
        line: _getLineNumber(buffer, foundIndex),
        column: foundIndex - lineStart + 1,
        matchedText: buffer.substring(foundIndex, foundIndex + query.length),
        lineContent: line,
      ));

      index = foundIndex + 1;
    }

    return results;
  }

  int _getLineNumber(String content, int index) {
    return '\n'.allMatches(content.substring(0, index)).length + 1;
  }

  @override
  Future<void> replace(
    TabModel tab,
    String searchPattern,
    String replacement,
    ReplaceOptions options,
  ) async {
    throw UnsupportedError('Terminal content cannot be replaced');
  }

  // State management
  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    return {
      'buffer': tab.metadata['buffer'],
      'cwd': tab.metadata['cwd'],
      'history': _commandHistory[tab.id] ?? [],
      'scrollPosition': tab.metadata['scrollPosition'] ?? 0.0,
      'type': tab.metadata['type'],
      'host': tab.metadata['host'],
      'port': tab.metadata['port'],
      'username': tab.metadata['username'],
      'connectionStatus': tab.metadata['connectionStatus'],
    };
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    tab.metadata['buffer'] = state['buffer'];
    tab.metadata['cwd'] = state['cwd'];
    tab.metadata['history'] = state['history'] ?? [];
    tab.metadata['scrollPosition'] = state['scrollPosition'] ?? 0.0;
    tab.metadata['type'] = state['type'];
    tab.metadata['host'] = state['host'];
    tab.metadata['port'] = state['port'];
    tab.metadata['username'] = state['username'];
    tab.metadata['connectionStatus'] = state['connectionStatus'];
    
    // Restore command history
    if (state['history'] != null) {
      _commandHistory[tab.id] = List<String>.from(state['history']);
      _historyIndex[tab.id] = _commandHistory[tab.id]!.length;
    }
  }

  // Theme and appearance
  TerminalTheme getTerminalTheme({required bool isDark}) {
    if (isDark) {
      return const TerminalTheme(
        cursor: Color(0xFFE0E0E0),
        selection: Color(0xFF3A3A3A),
        foreground: Color(0xFFE0E0E0),
        background: Color(0xFF000000),
        black: Color(0xFF000000),
        red: Color(0xFFCD3131),
        green: Color(0xFF0DBC79),
        yellow: Color(0xFFE5E510),
        blue: Color(0xFF2472C8),
        magenta: Color(0xFFBC3FBC),
        cyan: Color(0xFF11A8CD),
        white: Color(0xFFE5E5E5),
        brightBlack: Color(0xFF666666),
        brightRed: Color(0xFFF14C4C),
        brightGreen: Color(0xFF23D18B),
        brightYellow: Color(0xFFF5F543),
        brightBlue: Color(0xFF3B8EEA),
        brightMagenta: Color(0xFFD670D6),
        brightCyan: Color(0xFF29B8DB),
        brightWhite: Color(0xFFFFFFFF),
        searchHitBackground: Color(0xFFFFFF00),
        searchHitBackgroundCurrent: Color(0xFFFF8C00),
        searchHitForeground: Color(0xFF000000),
      );
    } else {
      return const TerminalTheme(
        cursor: Color(0xFF000000),
        selection: Color(0xFFE0E0E0),
        foreground: Color(0xFF000000),
        background: Color(0xFFFFFFFF),
        black: Color(0xFF000000),
        red: Color(0xFFCD3131),
        green: Color(0xFF00BC00),
        yellow: Color(0xFF949800),
        blue: Color(0xFF0451A5),
        magenta: Color(0xFFBC05BC),
        cyan: Color(0xFF0598BC),
        white: Color(0xFF555555),
        brightBlack: Color(0xFF686868),
        brightRed: Color(0xFFCD3131),
        brightGreen: Color(0xFF00BC00),
        brightYellow: Color(0xFF949800),
        brightBlue: Color(0xFF0451A5),
        brightMagenta: Color(0xFFBC05BC),
        brightCyan: Color(0xFF0598BC),
        brightWhite: Color(0xFFA5A5A5),
        searchHitBackground: Color(0xFFFFFF00),
        searchHitBackgroundCurrent: Color(0xFFFF8C00),
        searchHitForeground: Color(0xFF000000),
      );
    }
  }

  void setFontSize(double size) {
    _fontSize = size.clamp(_minFontSize, _maxFontSize);
  }

  void increaseFontSize() {
    setFontSize(_fontSize + 1);
  }

  void decreaseFontSize() {
    setFontSize(_fontSize - 1);
  }
}