import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import 'dart:convert';
import 'package:flutter_pty/flutter_pty.dart';
import '../services/pty_service.dart';
import '../core/content/content_provider.dart';
import '../core/content/content_capabilities.dart';
import '../core/content/models/search_models.dart';
import '../core/models/tab_model.dart';
import '../core/plugins/plugin.dart';
import '../widgets/terminal_content_widget.dart';
import '../widgets/enhanced_terminal_widget.dart';

/// Provides real terminal emulator functionality using PTY
/// 
/// This provider enables real terminal emulation within ViloTerm, supporting
/// both local terminal sessions and SSH connections using PTY backend.
class TerminalContentProvider extends ContentProvider {
  final Map<String, Terminal> _terminals = {};
  final Map<String, Pty> _ptyInstances = {};
  final Map<String, String> _terminalBuffers = {};
  final Map<String, DateTime> _lastActivityTime = {};
  
  bool _isInitialized = false;
  bool _isDisposed = false;
  double _fontSize = 12.0;
  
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
  List<String> get supportedFileExtensions => [];

  @override
  List<String> get supportedMimeTypes => [];

  @override
  List<String> get dependencies => [];

  @override
  PluginMetadata get metadata => PluginMetadata(
        description: description,
        author: 'ViloTerm Team',
        homepage: 'https://viloterm.dev',
      );

  @override
  Future<void> activate() async {
    await initialize();
  }

  @override
  Future<void> deactivate() async {
    await dispose();
  }

  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    return {
      'type': tab.metadata['type'],
      'lastActivity': _lastActivityTime[tab.id]?.toIso8601String(),
    };
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    // Terminal sessions cannot be restored, create new one
    tab.metadata['restored'] = true;
  }

  @override
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options) async {
    // Terminal content is not editable for replacement
    throw UnsupportedError('Terminal content does not support text replacement');
  }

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
  String get description => 'Provides real terminal emulator functionality with PTY support';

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
    
    // Dispose all PTY instances and terminals
    for (final pty in _ptyInstances.values) {
      pty.kill();
    }
    
    _terminals.clear();
    _ptyInstances.clear();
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
      title: 'Terminal',
      contentType: 'terminal',
      metadata: {
        'type': 'local',
        'cwd': '/home/user',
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
    return EnhancedTerminalWidget(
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
      
      // Create PTY instance
      final pty = PTYService.createLocalTerminal();
      
      // Connect terminal to PTY
      terminal.onOutput = (data) {
        pty.write(const Utf8Encoder().convert(data));
      };
      
      pty.output.listen((data) {
        terminal.write(String.fromCharCodes(data));
        _terminalBuffers[tab.id] = (_terminalBuffers[tab.id] ?? '') + String.fromCharCodes(data);
        tab.metadata['buffer'] = _terminalBuffers[tab.id];
        _lastActivityTime[tab.id] = DateTime.now();
      });
      
      // Handle PTY exit
      pty.exitCode.then((code) {
        terminal.write('\r\n[Process exited with code $code]\r\n');
        tab.metadata['exited'] = true;
      });
      
      _ptyInstances[tab.id] = pty;
      _terminals[tab.id] = terminal;
      _lastActivityTime[tab.id] = DateTime.now();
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
      _ptyInstances[id]?.kill();
      _ptyInstances.remove(id);
      _terminals.remove(id);
      _terminalBuffers.remove(id);
      _lastActivityTime.remove(id);
    }
  }

  Future<void> disposeTerminal(String tabId) async {
    _ptyInstances[tabId]?.kill();
    _ptyInstances.remove(tabId);
    _terminals.remove(tabId);
    _terminalBuffers.remove(tabId);
    _lastActivityTime.remove(tabId);
  }
  
  /// Resize terminal (for PTY support)
  void resizeTerminal(String tabId, int rows, int cols) {
    _ptyInstances[tabId]?.resize(rows, cols);
  }

  // Terminal operations (simplified for PTY)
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
    // Dispose existing PTY and terminal
    await disposeTerminal(tab.id);
    
    // Create new one (will be created on next getOrCreateTerminal call)
    tab.metadata['reset'] = true;
  }

  // Font size management
  void increaseFontSize() {
    if (_fontSize < _maxFontSize) {
      _fontSize += 1.0;
    }
  }

  void decreaseFontSize() {
    if (_fontSize > _minFontSize) {
      _fontSize -= 1.0;
    }
  }

  void setFontSize(double size) {
    _fontSize = size.clamp(_minFontSize, _maxFontSize);
  }

  Future<void> disconnectSSH(TabModel tab) async {
    tab.metadata['connectionStatus'] = 'disconnected';
    
    final terminal = await getOrCreateTerminal(tab);
    terminal.write('\r\nConnection closed.\r\n');
  }

  TerminalTheme getTerminalTheme({required bool isDark}) {
    if (isDark) {
      return const TerminalTheme(
        cursor: Color(0xFFE0E0E0),
        selection: Color(0x40808080),
        foreground: Color(0xFFE0E0E0),
        background: Color(0xFF1E1E1E),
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
        searchHitBackground: Color(0xFF444444),
        searchHitBackgroundCurrent: Color(0xFF666666),
        searchHitForeground: Color(0xFFFFFFFF),
      );
    } else {
      return const TerminalTheme(
        cursor: Color(0xFF000000),
        selection: Color(0x40404040),
        foreground: Color(0xFF1E1E1E),
        background: Color(0xFFFAFAFA),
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
        searchHitBackground: Color(0xFFDDDDDD),
        searchHitBackgroundCurrent: Color(0xFFBBBBBB),
        searchHitForeground: Color(0xFF000000),
      );
    }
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
    final lines = buffer.split('\n');
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final matches = _findMatches(line, query, options);
      
      for (final match in matches) {
        results.add(SearchResult(
          filePath: tab.id,
          line: i + 1,
          column: match['start']! + 1,
          lineContent: line,
          matchedText: query,
        ));
      }
    }
    
    return results;
  }
  
  List<Map<String, int>> _findMatches(String text, String query, SearchOptions options) {
    final matches = <Map<String, int>>[];
    final searchText = options.caseSensitive ? text : text.toLowerCase();
    final searchQuery = options.caseSensitive ? query : query.toLowerCase();
    
    if (options.useRegex) {
      try {
        final regex = RegExp(searchQuery, caseSensitive: options.caseSensitive);
        final regexMatches = regex.allMatches(searchText);
        
        for (final match in regexMatches) {
          matches.add({'start': match.start, 'end': match.end});
        }
      } catch (e) {
        // Invalid regex, fall back to literal search
        return _findLiteralMatches(searchText, searchQuery);
      }
    } else {
      return _findLiteralMatches(searchText, searchQuery);
    }
    
    return matches;
  }
  
  List<Map<String, int>> _findLiteralMatches(String text, String query) {
    final matches = <Map<String, int>>[];
    int index = 0;
    
    while ((index = text.indexOf(query, index)) != -1) {
      matches.add({'start': index, 'end': index + query.length});
      index += query.length;
    }
    
    return matches;
  }
}