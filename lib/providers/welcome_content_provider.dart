import 'package:flutter/material.dart';
import '../core/content/content_provider.dart';
import '../core/content/content_capabilities.dart';
import '../core/content/models/search_models.dart';
import '../core/models/tab_model.dart';
import '../core/plugins/plugin.dart';
import '../widgets/welcome_content_widget.dart';

/// Content provider for the welcome screen
/// 
/// Displays a welcome screen with quick actions for common tasks
/// (terminal, SSH, HTML, folders) and a list of recent files.
/// 
/// ## Features
/// - Quick action cards for common operations
/// - Recent files list with caching (5-minute TTL)
/// - Theme-aware responsive design
/// - State serialization support
/// 
/// ## Usage
/// ```dart
/// final provider = WelcomeContentProvider();
/// await provider.initialize();
/// 
/// final tab = TabModel(
///   id: 'welcome-1',
///   title: 'Welcome',
///   contentType: 'welcome',
/// );
/// 
/// final widget = provider.buildContent(context, tab);
/// ```
/// 
/// ## Integration
/// This provider integrates with:
/// - Plugin Manager for registration
/// - Tab System for content display
/// - Service Locator for dependencies (future)
/// - Event Bus for notifications (future)
class WelcomeContentProvider extends ContentProvider {
  @override
  String get providerId => 'welcome';

  @override
  String get displayName => 'Welcome';

  @override
  IconData get icon => Icons.home;

  @override
  List<String> get supportedFileExtensions => [];

  @override
  List<String> get supportedMimeTypes => [];

  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: false,
    saveable: false,
    reloadable: true,
    searchable: false,
    printable: false,
  );

  // Plugin metadata
  @override
  String get id => 'welcome-provider';

  @override
  String get name => 'Welcome Content Provider';

  @override
  String get version => '1.0.0';

  @override
  List<String> get dependencies => [];

  @override
  PluginMetadata get metadata => const PluginMetadata(
    author: 'ViloTerm Team',
    description: 'Welcome screen content provider with quick actions',
  );

  String get description => 'Welcome screen content provider with quick actions';

  bool _isInitialized = false;
  bool _isDisposed = false;

  bool get isInitialized => _isInitialized;
  bool get isDisposed => _isDisposed;

  // Cache for recent files to avoid repeated async calls
  List<RecentFileItem>? _cachedRecentFiles;
  DateTime? _cacheTimestamp;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    // Initialize welcome provider
    _isInitialized = true;
  }

  @override
  Future<void> activate() async {
    // Activation logic if needed
  }

  @override
  Future<void> deactivate() async {
    // Deactivation logic if needed
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    _isInitialized = false;
    _cachedRecentFiles = null;
    _cacheTimestamp = null;
  }

  @override
  bool canHandle(String filePath) {
    // Welcome provider doesn't handle files
    return false;
  }

  @override
  Future<TabModel> createTabForFile(String filePath) {
    throw UnsupportedError('Welcome provider does not support file handling');
  }

  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    return WelcomeContentWidget(
      onNewTerminal: createNewTerminal,
      onSshConnection: openSshConnection,
      onOpenHtml: openHtmlFile,
      onOpenFolder: openFolder,
      onOpenRecent: openRecentFile,
      getRecentFiles: getRecentFiles,
    );
  }

  @override
  Future<void> saveContent(TabModel tab) async {
    // Welcome content doesn't need saving
  }

  @override
  Future<void> reloadContent(TabModel tab) async {
    // Welcome content can be reloaded (refresh recent files, etc.)
  }

  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    return {
      'timestamp': DateTime.now().toIso8601String(),
      'version': '1.0',
    };
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    // Welcome state restoration is minimal
    // Could restore user preferences, recent files, etc.
  }

  @override
  Future<List<SearchResult>> search(TabModel tab, String query, SearchOptions options) {
    throw UnsupportedError('Welcome provider does not support search');
  }

  @override
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options) {
    throw UnsupportedError('Welcome provider does not support replace');
  }

  // Welcome-specific actions

  /// Create a new terminal tab
  Future<TabModel> createNewTerminal() async {
    final id = _generateTabId('terminal');
    return TabModel(
      id: id,
      title: 'Terminal',
      contentType: 'terminal',
      metadata: {
        'workingDirectory': '~',
      },
    );
  }

  /// Open SSH connection
  Future<TabModel> openSshConnection(String host) async {
    final id = _generateTabId('ssh');
    return TabModel(
      id: id,
      title: 'SSH: $host',
      contentType: 'terminal',
      metadata: {
        'connectionType': 'ssh',
        'host': host,
      },
    );
  }

  /// Open HTML file
  Future<TabModel> openHtmlFile(String filePath) async {
    final fileName = _extractFileName(filePath);
    final id = _generateTabId('html');
    return TabModel(
      id: id,
      title: fileName,
      contentType: 'html',
      metadata: {
        'filePath': filePath,
      },
    );
  }

  /// Open folder
  Future<TabModel> openFolder(String folderPath) async {
    final folderName = _extractFileName(folderPath);
    final id = _generateTabId('folder');
    return TabModel(
      id: id,
      title: folderName,
      contentType: 'folder',
      metadata: {
        'folderPath': folderPath,
      },
    );
  }

  /// Get recent files with caching
  Future<List<RecentFileItem>> getRecentFiles() async {
    // Return cached files if still fresh (5 minutes)
    if (_cachedRecentFiles != null && _cacheTimestamp != null) {
      final cacheAge = DateTime.now().difference(_cacheTimestamp!);
      if (cacheAge.inMinutes < 5) {
        return _cachedRecentFiles!;
      }
    }

    // Fetch fresh recent files (mock for now, will integrate with workspace service)
    final recentFiles = await _fetchRecentFiles();
    
    // Update cache
    _cachedRecentFiles = recentFiles;
    _cacheTimestamp = DateTime.now();
    
    return recentFiles;
  }

  /// Internal method to fetch recent files
  Future<List<RecentFileItem>> _fetchRecentFiles() async {
    // TODO: Integrate with workspace service when available
    // For now, return mock data
    return [
      RecentFileItem(
        path: '/home/user/Documents/index.html',
        type: 'html',
        lastOpened: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      RecentFileItem(
        path: 'SSH: user@192.168.1.100',
        type: 'ssh',
        lastOpened: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];
  }

  // Helper methods
  
  /// Generate unique tab ID
  String _generateTabId(String prefix) {
    return '$prefix-${DateTime.now().millisecondsSinceEpoch}';
  }
  
  /// Extract file name from path
  String _extractFileName(String path) {
    if (path.isEmpty) return 'Untitled';
    final parts = path.split('/');
    return parts.last.isEmpty ? parts[parts.length - 2] : parts.last;
  }
  
  /// Clear cached recent files
  void clearRecentFilesCache() {
    _cachedRecentFiles = null;
    _cacheTimestamp = null;
  }

  /// Open recent file
  Future<TabModel> openRecentFile(RecentFileItem item) async {
    if (item.path.isEmpty) {
      throw ArgumentError('Invalid recent file path');
    }

    switch (item.type) {
      case 'html':
        return openHtmlFile(item.path);
      case 'ssh':
        final host = item.path.replaceFirst('SSH: ', '');
        return openSshConnection(host);
      case 'terminal':
        return createNewTerminal();
      default:
        final id = _generateTabId('file');
        return TabModel(
          id: id,
          title: _extractFileName(item.path),
          contentType: item.type,
          metadata: {
            'filePath': item.path,
          },
        );
    }
  }
}

/// Model for recent file items
class RecentFileItem {
  final String path;
  final String type;
  final DateTime lastOpened;

  RecentFileItem({
    required this.path,
    required this.type,
    required this.lastOpened,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecentFileItem &&
          runtimeType == other.runtimeType &&
          path == other.path &&
          type == other.type;

  @override
  int get hashCode => path.hashCode ^ type.hashCode;
}