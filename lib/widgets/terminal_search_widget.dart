import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/terminal/terminal_buffer_manager.dart';

/// Advanced search widget for terminal with highlighting and navigation
class TerminalSearchWidget extends StatefulWidget {
  final TerminalBufferManager bufferManager;
  final VoidCallback onClose;
  final Function(BufferMatch)? onMatchSelected;
  final bool showReplaceOptions;
  
  const TerminalSearchWidget({
    super.key,
    required this.bufferManager,
    required this.onClose,
    this.onMatchSelected,
    this.showReplaceOptions = false,
  });
  
  @override
  State<TerminalSearchWidget> createState() => _TerminalSearchWidgetState();
}

class _TerminalSearchWidgetState extends State<TerminalSearchWidget> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _replaceController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  
  List<BufferMatch> _matches = [];
  int _currentMatchIndex = 0;
  bool _caseSensitive = false;
  bool _useRegex = false;
  bool _wholeWord = false;
  bool _showOptions = false;
  
  // Search statistics
  int _totalMatches = 0;
  int _totalLines = 0;
  Duration _searchDuration = Duration.zero;
  
  @override
  void initState() {
    super.initState();
    _searchFocusNode.requestFocus();
    _searchController.addListener(_performSearch);
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _replaceController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }
  
  void _performSearch() {
    final query = _searchController.text;
    
    if (query.isEmpty) {
      setState(() {
        _matches = [];
        _currentMatchIndex = 0;
        _totalMatches = 0;
      });
      return;
    }
    
    final stopwatch = Stopwatch()..start();
    
    String searchQuery = query;
    if (_wholeWord) {
      searchQuery = '\\b$query\\b';
    }
    
    if (_useRegex) {
      try {
        RegExp(searchQuery);
      } catch (e) {
        // Invalid regex, don't search
        setState(() {
          _matches = [];
          _totalMatches = 0;
        });
        return;
      }
    }
    
    _matches = widget.bufferManager.search(
      searchQuery,
      caseSensitive: _caseSensitive,
    );
    
    stopwatch.stop();
    
    setState(() {
      _totalMatches = _matches.length;
      _totalLines = widget.bufferManager.length;
      _searchDuration = stopwatch.elapsed;
      _currentMatchIndex = _matches.isNotEmpty ? 0 : -1;
    });
    
    if (_matches.isNotEmpty && widget.onMatchSelected != null) {
      widget.onMatchSelected!(_matches[_currentMatchIndex]);
      widget.bufferManager.scrollToLine(_matches[_currentMatchIndex].lineNumber);
    }
  }
  
  void _nextMatch() {
    if (_matches.isEmpty) return;
    
    setState(() {
      _currentMatchIndex = (_currentMatchIndex + 1) % _matches.length;
    });
    
    if (widget.onMatchSelected != null) {
      widget.onMatchSelected!(_matches[_currentMatchIndex]);
      widget.bufferManager.scrollToLine(_matches[_currentMatchIndex].lineNumber);
    }
  }
  
  void _previousMatch() {
    if (_matches.isEmpty) return;
    
    setState(() {
      _currentMatchIndex = (_currentMatchIndex - 1 + _matches.length) % _matches.length;
    });
    
    if (widget.onMatchSelected != null) {
      widget.onMatchSelected!(_matches[_currentMatchIndex]);
      widget.bufferManager.scrollToLine(_matches[_currentMatchIndex].lineNumber);
    }
  }
  
  void _toggleCaseSensitive() {
    setState(() {
      _caseSensitive = !_caseSensitive;
    });
    _performSearch();
  }
  
  void _toggleRegex() {
    setState(() {
      _useRegex = !_useRegex;
    });
    _performSearch();
  }
  
  void _toggleWholeWord() {
    setState(() {
      _wholeWord = !_wholeWord;
    });
    _performSearch();
  }
  
  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onClose();
      } else if (event.logicalKey == LogicalKeyboardKey.enter) {
        if (HardwareKeyboard.instance.isShiftPressed) {
          _previousMatch();
        } else {
          _nextMatch();
        }
      } else if (event.logicalKey == LogicalKeyboardKey.f3) {
        if (HardwareKeyboard.instance.isShiftPressed) {
          _previousMatch();
        } else {
          _nextMatch();
        }
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Focus(
      onKeyEvent: (node, event) {
        _handleKeyEvent(event);
        return KeyEventResult.handled;
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.primary.withOpacity(0.3),
              width: 2,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main search bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  // Search icon
                  Icon(
                    Icons.search,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  
                  // Search input
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search terminal...',
                        hintStyle: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  
                  // Match counter
                  if (_matches.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${_currentMatchIndex + 1}/$_totalMatches',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  
                  const SizedBox(width: 8),
                  
                  // Search options
                  IconButton(
                    icon: Icon(
                      _caseSensitive ? Icons.text_fields : Icons.text_fields_outlined,
                      size: 18,
                    ),
                    onPressed: _toggleCaseSensitive,
                    tooltip: 'Case sensitive (Alt+C)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    color: _caseSensitive ? theme.colorScheme.primary : null,
                  ),
                  IconButton(
                    icon: Icon(
                      _wholeWord ? Icons.text_format : Icons.text_format_outlined,
                      size: 18,
                    ),
                    onPressed: _toggleWholeWord,
                    tooltip: 'Whole word (Alt+W)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    color: _wholeWord ? theme.colorScheme.primary : null,
                  ),
                  IconButton(
                    icon: Icon(
                      _useRegex ? Icons.code : Icons.code_outlined,
                      size: 18,
                    ),
                    onPressed: _toggleRegex,
                    tooltip: 'Regular expression (Alt+R)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    color: _useRegex ? theme.colorScheme.primary : null,
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Navigation buttons
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_up, size: 20),
                    onPressed: _matches.isEmpty ? null : _previousMatch,
                    tooltip: 'Previous match (Shift+Enter)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                    onPressed: _matches.isEmpty ? null : _nextMatch,
                    tooltip: 'Next match (Enter)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Options toggle
                  IconButton(
                    icon: Icon(
                      _showOptions ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _showOptions = !_showOptions),
                    tooltip: 'More options',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                  ),
                  
                  // Close button
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: widget.onClose,
                    tooltip: 'Close (Esc)',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            
            // Replace bar (if enabled)
            if (widget.showReplaceOptions)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.surfaceVariant,
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.find_replace,
                      size: 20,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _replaceController,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Replace with...',
                          hintStyle: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.4),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _matches.isEmpty ? null : () {
                        // Replace current match
                      },
                      child: const Text('Replace', style: TextStyle(fontSize: 12)),
                    ),
                    TextButton(
                      onPressed: _matches.isEmpty ? null : () {
                        // Replace all matches
                      },
                      child: const Text('Replace All', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            
            // Extended options
            if (_showOptions)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.surfaceVariant,
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search statistics
                    Row(
                      children: [
                        Icon(
                          Icons.analytics,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Search Statistics',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      children: [
                        _buildStatChip(
                          'Matches',
                          _totalMatches.toString(),
                          Icons.search,
                          theme,
                        ),
                        _buildStatChip(
                          'Lines',
                          _totalLines.toString(),
                          Icons.format_list_numbered,
                          theme,
                        ),
                        _buildStatChip(
                          'Time',
                          '${_searchDuration.inMilliseconds}ms',
                          Icons.timer,
                          theme,
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Keyboard shortcuts
                    Row(
                      children: [
                        Icon(
                          Icons.keyboard,
                          size: 16,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Keyboard Shortcuts',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _buildShortcutChip('Enter', 'Next', theme),
                        _buildShortcutChip('Shift+Enter', 'Previous', theme),
                        _buildShortcutChip('F3', 'Find Next', theme),
                        _buildShortcutChip('Shift+F3', 'Find Previous', theme),
                        _buildShortcutChip('Alt+C', 'Case Sensitive', theme),
                        _buildShortcutChip('Alt+W', 'Whole Word', theme),
                        _buildShortcutChip('Alt+R', 'Regex', theme),
                        _buildShortcutChip('Esc', 'Close', theme),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatChip(String label, String value, IconData icon, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildShortcutChip(String key, String action, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(
          color: theme.colorScheme.surfaceVariant,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              key,
              style: const TextStyle(
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            action,
            style: TextStyle(
              fontSize: 10,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}