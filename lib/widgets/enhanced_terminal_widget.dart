import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:xterm/xterm.dart';
import '../core/models/tab_model.dart';
import '../providers/terminal_content_provider.dart';

/// Enhanced terminal widget with professional features
/// 
/// Provides improved rendering, performance optimizations, customization options,
/// and advanced input handling for a professional terminal experience.
class EnhancedTerminalWidget extends StatefulWidget {
  final TabModel tab;
  final TerminalContentProvider provider;
  final VoidCallback? onCopy;
  final VoidCallback? onPaste;
  final VoidCallback? onReset;
  final VoidCallback? onDisconnect;
  final VoidCallback? onFocusRequest;
  final Function(String)? onSearch;
  final Function(TerminalConfiguration)? onConfigurationChanged;
  
  const EnhancedTerminalWidget({
    super.key,
    required this.tab,
    required this.provider,
    this.onCopy,
    this.onPaste,
    this.onReset,
    this.onDisconnect,
    this.onFocusRequest,
    this.onSearch,
    this.onConfigurationChanged,
  });

  @override
  State<EnhancedTerminalWidget> createState() => _EnhancedTerminalWidgetState();
}

class _EnhancedTerminalWidgetState extends State<EnhancedTerminalWidget> 
    with TickerProviderStateMixin {
  Terminal? _terminal;
  final TextEditingController _searchController = TextEditingController();
  late AnimationController _cursorBlinkController;
  late TerminalConfiguration _configuration;
  
  bool _isInitialized = false;
  bool _showSearchBar = false;
  bool _showConfigPanel = false;
  String? _selectedText;
  List<SearchMatch> _searchMatches = [];
  int _currentSearchIndex = 0;
  
  // Performance tracking
  int _frameCount = 0;
  DateTime _lastFpsUpdate = DateTime.now();
  double _currentFps = 60.0;

  @override
  void initState() {
    super.initState();
    _configuration = TerminalConfiguration.defaultConfig();
    _initializeTerminal();
    _setupCursorAnimation();
  }

  void _setupCursorAnimation() {
    _cursorBlinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  Future<void> _initializeTerminal() async {
    try {
      _terminal = await widget.provider.getOrCreateTerminal(widget.tab);
      
      // Apply configuration
      _applyConfiguration();
      
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e, stack) {
      print('ERROR: Failed to initialize terminal: $e');
      print('Stack trace: $stack');
    }
  }

  void _applyConfiguration() {
    if (_terminal == null) return;
    
    // Note: Terminal buffer size is set at creation time
    // Cannot be changed dynamically in xterm 4.0
    
    // Terminal will be re-rendered with new configuration
    setState(() {});
    
    // Notify parent if needed
    widget.onConfigurationChanged?.call(_configuration);
  }

  Color _getStatusColor() {
    final status = widget.tab.metadata['connectionStatus'];
    switch (status) {
      case 'connected':
        return Colors.green[400]!;
      case 'disconnected':
      case 'failed':
        return Colors.red[400]!;
      case 'connecting':
        return Colors.yellow[400]!;
      default:
        return Colors.green[400]!; // Local terminal
    }
  }

  String _getTerminalTitle() {
    if (widget.tab.metadata['title'] != null) {
      return widget.tab.metadata['title'];
    }
    
    if (widget.tab.metadata['type'] == 'ssh') {
      final username = widget.tab.metadata['username'] ?? 'user';
      final host = widget.tab.metadata['host'] ?? 'unknown';
      return 'SSH: $username@$host';
    }
    
    return 'Local Terminal';
  }

  void _handleCopy() {
    if (_selectedText != null && _selectedText!.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: _selectedText!));
      _showSnackBar('Copied to clipboard');
    } else if (widget.onCopy != null) {
      widget.onCopy!();
    }
  }

  void _handlePaste() async {
    if (widget.onPaste != null) {
      widget.onPaste!();
    } else {
      final data = await Clipboard.getData('text/plain');
      if (data != null && data.text != null && _terminal != null) {
        _terminal!.write(data.text!);
      }
    }
  }

  void _handleReset() {
    if (widget.onReset != null) {
      widget.onReset!();
    } else {
      widget.provider.resetTerminal(widget.tab).then((_) {
        _initializeTerminal();
      });
    }
  }

  void _handleSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchMatches.clear();
        _currentSearchIndex = 0;
      });
      return;
    }

    // Perform search in terminal buffer
    _performSearch(query);
    
    if (widget.onSearch != null) {
      widget.onSearch!(query);
    }
  }

  void _performSearch(String query) {
    // This is a simplified search implementation
    // In production, you'd search the terminal buffer directly
    setState(() {
      _searchMatches = []; // Would populate with actual matches
      _currentSearchIndex = 0;
    });
  }

  void _nextSearchMatch() {
    if (_searchMatches.isNotEmpty) {
      setState(() {
        _currentSearchIndex = (_currentSearchIndex + 1) % _searchMatches.length;
      });
      _scrollToMatch(_searchMatches[_currentSearchIndex]);
    }
  }

  void _previousSearchMatch() {
    if (_searchMatches.isNotEmpty) {
      setState(() {
        _currentSearchIndex = (_currentSearchIndex - 1 + _searchMatches.length) % _searchMatches.length;
      });
      _scrollToMatch(_searchMatches[_currentSearchIndex]);
    }
  }

  void _scrollToMatch(SearchMatch match) {
    // Scroll terminal to show the match
    // Implementation depends on terminal buffer API
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showContextMenu(Offset position) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: <PopupMenuEntry>[
        const PopupMenuItem(
          value: 'copy',
          child: Row(
            children: [
              Icon(Icons.content_copy, size: 16),
              SizedBox(width: 8),
              Text('Copy'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'paste',
          child: Row(
            children: [
              Icon(Icons.content_paste, size: 16),
              SizedBox(width: 8),
              Text('Paste'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'search',
          child: Row(
            children: [
              Icon(Icons.search, size: 16),
              SizedBox(width: 8),
              Text('Search'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'clear',
          child: Row(
            children: [
              Icon(Icons.clear, size: 16),
              SizedBox(width: 8),
              Text('Clear'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'config',
          child: Row(
            children: [
              Icon(Icons.settings, size: 16),
              SizedBox(width: 8),
              Text('Configure'),
            ],
          ),
        ),
      ],
    ).then((value) {
      switch (value) {
        case 'copy':
          _handleCopy();
          break;
        case 'paste':
          _handlePaste();
          break;
        case 'search':
          setState(() => _showSearchBar = true);
          break;
        case 'clear':
          _handleReset();
          break;
        case 'config':
          setState(() => _showConfigPanel = !_showConfigPanel);
          break;
      }
    });
  }

  Widget _buildToolbar(ThemeData theme) {
    final isSSH = widget.tab.metadata['type'] == 'ssh';
    final connectionStatus = widget.tab.metadata['connectionStatus'];

    return Container(
      constraints: BoxConstraints(
        minHeight: 32,
        maxHeight: _showSearchBar ? 62 : 32,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.95),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Main toolbar
          Container(
            height: 32,
            child: Row(
              children: [
                const SizedBox(width: 8),
                // Status indicator
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _getStatusColor(),
                    boxShadow: [
                      BoxShadow(
                        color: _getStatusColor().withOpacity(0.5),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Title
                Text(
                  _getTerminalTitle(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 16),
                // FPS indicator (debug)
                if (_configuration.showPerformanceOverlay)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${_currentFps.toStringAsFixed(0)} FPS',
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                const Spacer(),
                
                // Action buttons
                _buildToolbarButton(
                  icon: Icons.search,
                  tooltip: 'Search (Ctrl+F)',
                  onPressed: () => setState(() => _showSearchBar = !_showSearchBar),
                ),
                _buildToolbarButton(
                  icon: Icons.content_copy,
                  tooltip: 'Copy (Ctrl+C)',
                  onPressed: _handleCopy,
                ),
                _buildToolbarButton(
                  icon: Icons.content_paste,
                  tooltip: 'Paste (Ctrl+V)',
                  onPressed: _handlePaste,
                ),
                
                const SizedBox(width: 8),
                
                // Font size controls
                _buildToolbarButton(
                  icon: Icons.remove,
                  tooltip: 'Decrease font size',
                  onPressed: () {
                    setState(() {
                      _configuration = _configuration.copyWith(
                        fontSize: (_configuration.fontSize - 1).clamp(8, 32),
                      );
                    });
                    _applyConfiguration();
                  },
                ),
                Text(
                  '${_configuration.fontSize}',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                _buildToolbarButton(
                  icon: Icons.add,
                  tooltip: 'Increase font size',
                  onPressed: () {
                    setState(() {
                      _configuration = _configuration.copyWith(
                        fontSize: (_configuration.fontSize + 1).clamp(8, 32),
                      );
                    });
                    _applyConfiguration();
                  },
                ),
                
                const SizedBox(width: 8),
                
                _buildToolbarButton(
                  icon: Icons.refresh,
                  tooltip: connectionStatus == 'disconnected' ? 'Reconnect' : 'Reset',
                  onPressed: _handleReset,
                ),
                
                if (isSSH && connectionStatus == 'connected')
                  _buildToolbarButton(
                    icon: Icons.link_off,
                    tooltip: 'Disconnect',
                    onPressed: widget.onDisconnect,
                  ),
                
                _buildToolbarButton(
                  icon: Icons.settings,
                  tooltip: 'Configure',
                  onPressed: () => setState(() => _showConfigPanel = !_showConfigPanel),
                ),
                
                const SizedBox(width: 8),
              ],
            ),
          ),
          
          // Search bar
          if (_showSearchBar)
            _buildSearchBar(theme),
        ],
      ),
    );
  }

  Widget _buildToolbarButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 16),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        children: [
          Icon(
            Icons.search,
            size: 16,
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search terminal...',
                hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.3),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
              ),
              onChanged: _handleSearch,
              onSubmitted: (_) => _nextSearchMatch(),
            ),
          ),
          if (_searchMatches.isNotEmpty) ...[
            Text(
              '${_currentSearchIndex + 1}/${_searchMatches.length}',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
            const SizedBox(width: 8),
            _buildToolbarButton(
              icon: Icons.keyboard_arrow_up,
              tooltip: 'Previous match',
              onPressed: _previousSearchMatch,
            ),
            _buildToolbarButton(
              icon: Icons.keyboard_arrow_down,
              tooltip: 'Next match',
              onPressed: _nextSearchMatch,
            ),
          ],
          _buildToolbarButton(
            icon: Icons.close,
            tooltip: 'Close search',
            onPressed: () {
              setState(() {
                _showSearchBar = false;
                _searchController.clear();
                _searchMatches.clear();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildConfigPanel(ThemeData theme) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: _showConfigPanel ? 120 : 0,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: _showConfigPanel
          ? Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Terminal Configuration',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _showConfigPanel = false),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Cursor style
                      _buildConfigOption(
                        label: 'Cursor',
                        child: DropdownButton<TerminalCursorStyle>(
                          value: _configuration.cursorStyle,
                          items: TerminalCursorStyle.values.map((style) {
                            return DropdownMenuItem(
                              value: style,
                              child: Text(
                                style.name,
                                style: const TextStyle(fontSize: 11),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _configuration = _configuration.copyWith(
                                  cursorStyle: value,
                                );
                              });
                              _applyConfiguration();
                            }
                          },
                          isDense: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Scrollback lines
                      _buildConfigOption(
                        label: 'Scrollback',
                        child: SizedBox(
                          width: 100,
                          child: TextField(
                            style: const TextStyle(fontSize: 11),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                            controller: TextEditingController(
                              text: _configuration.scrollbackLines.toString(),
                            ),
                            onSubmitted: (value) {
                              final lines = int.tryParse(value);
                              if (lines != null && lines > 0) {
                                setState(() {
                                  _configuration = _configuration.copyWith(
                                    scrollbackLines: lines,
                                  );
                                });
                                _applyConfiguration();
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Performance overlay
                      _buildConfigOption(
                        label: 'Show FPS',
                        child: Switch(
                          value: _configuration.showPerformanceOverlay,
                          onChanged: (value) {
                            setState(() {
                              _configuration = _configuration.copyWith(
                                showPerformanceOverlay: value,
                              );
                            });
                            _applyConfiguration();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildConfigOption({
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Track FPS
    _frameCount++;
    final now = DateTime.now();
    if (now.difference(_lastFpsUpdate).inMilliseconds >= 1000) {
      _currentFps = _frameCount * 1000 / now.difference(_lastFpsUpdate).inMilliseconds;
      _frameCount = 0;
      _lastFpsUpdate = now;
    }

    return Container(
      color: _configuration.backgroundColor ?? Colors.black,
      child: Column(
        children: [
          _buildToolbar(theme),
          _buildConfigPanel(theme),
          
          // Terminal view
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
                    hardwareKeyboardOnly: true, // We're on desktop, use hardware keyboard
                    onSecondaryTapDown: (details, offset) {
                      _showContextMenu(details.globalPosition);
                    },
                  )
                : const Center(
                    child: CircularProgressIndicator(),
                  ),
          ),
        ],
      ),
    );
  }

  TerminalTheme _buildTerminalTheme(bool isDark) {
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

  TerminalCursorType _mapCursorStyle(TerminalCursorStyle style) {
    switch (style) {
      case TerminalCursorStyle.block:
        return TerminalCursorType.block;
      case TerminalCursorStyle.underline:
        return TerminalCursorType.underline;
      case TerminalCursorStyle.bar:
        return TerminalCursorType.verticalBar;
    }
  }

  @override
  void dispose() {
    _cursorBlinkController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}

/// Terminal configuration
class TerminalConfiguration {
  final double fontSize;
  final String fontFamily;
  final double lineHeight;
  final TerminalCursorStyle cursorStyle;
  final int scrollbackLines;
  final bool showPerformanceOverlay;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const TerminalConfiguration({
    required this.fontSize,
    required this.fontFamily,
    required this.lineHeight,
    required this.cursorStyle,
    required this.scrollbackLines,
    required this.showPerformanceOverlay,
    this.backgroundColor,
    this.foregroundColor,
  });

  factory TerminalConfiguration.defaultConfig() {
    return const TerminalConfiguration(
      fontSize: 14,
      fontFamily: 'monospace',
      lineHeight: 1.2,
      cursorStyle: TerminalCursorStyle.block,
      scrollbackLines: 1000,
      showPerformanceOverlay: false,
    );
  }

  TerminalConfiguration copyWith({
    double? fontSize,
    String? fontFamily,
    double? lineHeight,
    TerminalCursorStyle? cursorStyle,
    int? scrollbackLines,
    bool? showPerformanceOverlay,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    return TerminalConfiguration(
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      lineHeight: lineHeight ?? this.lineHeight,
      cursorStyle: cursorStyle ?? this.cursorStyle,
      scrollbackLines: scrollbackLines ?? this.scrollbackLines,
      showPerformanceOverlay: showPerformanceOverlay ?? this.showPerformanceOverlay,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      foregroundColor: foregroundColor ?? this.foregroundColor,
    );
  }
}

/// Cursor style options
enum TerminalCursorStyle {
  block,
  underline,
  bar,
}

/// Search match in terminal
class SearchMatch {
  final int line;
  final int column;
  final int length;
  final String text;

  const SearchMatch({
    required this.line,
    required this.column,
    required this.length,
    required this.text,
  });
}