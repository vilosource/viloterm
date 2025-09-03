import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';
import '../core/models/tab_model.dart';
import '../providers/terminal_content_provider.dart';

/// Widget for displaying terminal content
/// 
/// Provides a terminal emulator interface with toolbar controls,
/// copy/paste functionality, and SSH connection management.
class TerminalContentWidget extends StatefulWidget {
  final TabModel tab;
  final TerminalContentProvider provider;
  final VoidCallback? onCopy;
  final VoidCallback? onPaste;
  final VoidCallback? onReset;
  final VoidCallback? onDisconnect;
  final VoidCallback? onFocusRequest;
  final Function(String)? onSearch;
  final bool showFontSizeControls;
  final bool showSearchBar;

  const TerminalContentWidget({
    super.key,
    required this.tab,
    required this.provider,
    this.onCopy,
    this.onPaste,
    this.onReset,
    this.onDisconnect,
    this.onFocusRequest,
    this.onSearch,
    this.showFontSizeControls = false,
    this.showSearchBar = false,
  });

  @override
  State<TerminalContentWidget> createState() => _TerminalContentWidgetState();
}

class _TerminalContentWidgetState extends State<TerminalContentWidget> {
  Terminal? _terminal;
  final TextEditingController _searchController = TextEditingController();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeTerminal();
  }

  Future<void> _initializeTerminal() async {
    _terminal = await widget.provider.getOrCreateTerminal(widget.tab);
    
    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  Color _getStatusColor() {
    final status = widget.tab.metadata['connectionStatus'];
    if (status == 'connected') {
      return Colors.green[400]!;
    } else if (status == 'disconnected' || status == 'failed') {
      return Colors.red[400]!;
    } else if (status == 'connecting') {
      return Colors.yellow[400]!;
    } else {
      // Local terminal - always connected
      return Colors.green[400]!;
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
    if (widget.onCopy != null) {
      widget.onCopy!();
    } else {
      Clipboard.setData(const ClipboardData(text: 'Terminal content'));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Copied to clipboard'),
          duration: Duration(seconds: 1),
        ),
      );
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

  void _handleDisconnect() {
    if (widget.onDisconnect != null) {
      widget.onDisconnect!();
    } else {
      widget.provider.disconnectSSH(widget.tab).then((_) {
        setState(() {});
      });
    }
  }

  void _handleSearch(String query) {
    if (widget.onSearch != null) {
      widget.onSearch!(query);
    }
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
      items: [
        PopupMenuItem(
          value: 'copy',
          child: const Text('Copy'),
          onTap: _handleCopy,
        ),
        PopupMenuItem(
          value: 'paste',
          child: const Text('Paste'),
          onTap: _handlePaste,
        ),
        PopupMenuItem(
          value: 'clear',
          child: const Text('Clear'),
          onTap: _handleReset,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSSH = widget.tab.metadata['type'] == 'ssh';
    final connectionStatus = widget.tab.metadata['connectionStatus'];

    return Container(
      color: Colors.black,
      child: Column(
        children: [
          // Terminal toolbar
          Container(
            height: widget.showSearchBar ? 61 : 31, // Account for border width
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.3),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.surfaceVariant,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              children: [
                // Main toolbar
                SizedBox(
                  height: 30,
                  child: Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: _getStatusColor(),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _getTerminalTitle(),
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const Spacer(),
                      
                      // Font size controls
                      if (widget.showFontSizeControls) ...[
                        IconButton(
                          icon: const Icon(Icons.zoom_out, size: 16),
                          onPressed: () {
                            widget.provider.decreaseFontSize();
                            setState(() {});
                          },
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          tooltip: 'Decrease font size',
                        ),
                        IconButton(
                          icon: const Icon(Icons.zoom_in, size: 16),
                          onPressed: () {
                            widget.provider.increaseFontSize();
                            setState(() {});
                          },
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          tooltip: 'Increase font size',
                        ),
                        const SizedBox(width: 8),
                      ],
                      
                      // Copy/Paste/Reset buttons
                      IconButton(
                        icon: const Icon(Icons.content_copy, size: 16),
                        onPressed: _handleCopy,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        tooltip: 'Copy',
                      ),
                      IconButton(
                        icon: const Icon(Icons.content_paste, size: 16),
                        onPressed: _handlePaste,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        tooltip: 'Paste',
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 16),
                        onPressed: _handleReset,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        tooltip: connectionStatus == 'disconnected' ? 'Reconnect' : 'Reset',
                      ),
                      
                      // SSH disconnect button
                      if (isSSH && connectionStatus == 'connected')
                        IconButton(
                          icon: const Icon(Icons.link_off, size: 16),
                          onPressed: _handleDisconnect,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          tooltip: 'Disconnect',
                        ),
                      
                      // Search button
                      if (!widget.showSearchBar)
                        IconButton(
                          icon: const Icon(Icons.search, size: 16),
                          onPressed: () {
                            // Toggle search bar
                            setState(() {});
                          },
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          tooltip: 'Search',
                        ),
                    ],
                  ),
                ),
                
                // Search bar
                if (widget.showSearchBar)
                  SizedBox(
                    height: 30,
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
                            decoration: const InputDecoration(
                              hintText: 'Search terminal...',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                            ),
                            onSubmitted: _handleSearch,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          
          // Reconnect message for disconnected SSH
          if (isSSH && connectionStatus == 'disconnected')
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.orange[900],
              child: Row(
                children: [
                  const Icon(Icons.warning, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  const Text(
                    'Connection lost',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _handleReset,
                    child: const Text(
                      'Reconnect',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          
          // Terminal view
          Expanded(
            child: _isInitialized && _terminal != null
                ? GestureDetector(
                    onTap: () {
                      if (widget.onFocusRequest != null) {
                        widget.onFocusRequest!();
                      }
                    },
                    onSecondaryTapDown: (details) {
                      _showContextMenu(details.globalPosition);
                    },
                    child: TerminalView(
                      _terminal!,
                      theme: widget.provider.getTerminalTheme(isDark: isDark),
                      textStyle: TerminalStyle(
                        fontSize: widget.provider.fontSize,
                      ),
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(),
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}