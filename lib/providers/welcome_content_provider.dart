import 'package:flutter/material.dart';
import '../core/content/content_provider.dart';
import '../core/content/content_capabilities.dart';
import '../core/content/models/search_models.dart';
import '../core/models/tab_model.dart';
import '../core/plugins/plugin.dart';
import '../widgets/welcome_content_widget.dart';

/// Content provider for the welcome screen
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

  bool _isInitialized = false;
  bool _isDisposed = false;

  bool get isInitialized => _isInitialized;
  bool get isDisposed => _isDisposed;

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
    return TabModel(
      id: 'terminal-${DateTime.now().millisecondsSinceEpoch}',
      title: 'Terminal',
      contentType: 'terminal',
      metadata: {
        'workingDirectory': '~',
      },
    );
  }

  /// Open SSH connection
  Future<TabModel> openSshConnection(String host) async {
    return TabModel(
      id: 'ssh-${DateTime.now().millisecondsSinceEpoch}',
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
    final fileName = filePath.split('/').last;
    return TabModel(
      id: 'html-${DateTime.now().millisecondsSinceEpoch}',
      title: fileName,
      contentType: 'html',
      metadata: {
        'filePath': filePath,
      },
    );
  }

  /// Open folder
  Future<TabModel> openFolder(String folderPath) async {
    final folderName = folderPath.split('/').last;
    return TabModel(
      id: 'folder-${DateTime.now().millisecondsSinceEpoch}',
      title: folderName,
      contentType: 'folder',
      metadata: {
        'folderPath': folderPath,
      },
    );
  }

  /// Get recent files
  Future<List<RecentFileItem>> getRecentFiles() async {
    // Mock recent files for testing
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
        return TabModel(
          id: 'file-${DateTime.now().millisecondsSinceEpoch}',
          title: item.path.split('/').last,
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