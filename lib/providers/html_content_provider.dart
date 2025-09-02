import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/content/content_provider.dart';
import '../core/content/content_capabilities.dart';
import '../core/content/models/search_models.dart';
import '../core/models/tab_model.dart';
import '../core/plugins/plugin.dart';
import '../widgets/html_content_widget.dart';

/// Provides HTML viewing functionality with WebView support
/// 
/// This provider enables viewing HTML files and web content within the terminal
/// application using Flutter's WebView component.
class HtmlContentProvider extends ContentProvider {
  final Map<String, WebViewController> _controllers = {};
  final Map<String, DateTime> _lastReloadTimes = {};
  bool _isInitialized = false;
  bool _isDisposed = false;
  
  static const Duration _reloadThrottle = Duration(seconds: 1);

  @override
  String get providerId => 'html';

  @override
  String get displayName => 'HTML Viewer';

  @override
  IconData get icon => Icons.html;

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
    description: 'HTML content viewer using WebView',
    keywords: ['html', 'web', 'viewer'],
  );

  String get description => 'HTML content viewer using WebView';

  @override
  Future<void> activate() async {
    if (!_isInitialized) {
      await initialize();
    }
  }

  @override
  Future<void> deactivate() async {
    // Pause any ongoing operations but don't dispose
  }

  @override
  List<String> get supportedFileExtensions => ['.html', '.htm'];

  @override
  List<String> get supportedMimeTypes => ['text/html', 'application/xhtml+xml'];

  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
        editable: false,
        saveable: false,
        reloadable: true,
        searchable: true,
        printable: true,
        hasContextMenu: true,
      );


  bool get isInitialized => _isInitialized;
  bool get isDisposed => _isDisposed;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    // Check platform support for WebView
    if (defaultTargetPlatform == TargetPlatform.linux) {
      debugPrint('WebView not supported on Linux - HTML content will show fallback UI');
    } else {
      // Pre-configure WebView platform for supported platforms
      if (WebViewPlatform.instance == null) {
        // Platform will be auto-initialized when first WebViewController is created
      }
    }
    
    _isInitialized = true;
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    
    // Clear all controllers and associated data
    _controllers.clear();
    _lastReloadTimes.clear();
    _isDisposed = true;
  }

  /// Gets or creates a WebViewController for the given tab
  /// 
  /// Controllers are cached per tab to avoid recreating them unnecessarily.
  /// This improves performance and maintains navigation state.
  Future<WebViewController?> getOrCreateController(TabModel tab) async {
    // On Linux, WebView is not supported, return null
    if (defaultTargetPlatform == TargetPlatform.linux) {
      tab.metadata['error'] = 'WebView not supported on Linux desktop';
      tab.metadata['isLoading'] = false;
      return null;
    }
    
    if (!_controllers.containsKey(tab.id)) {
      try {
        final controller = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageStarted: (String url) {
                tab.metadata['isLoading'] = true;
                tab.metadata['currentUrl'] = url;
              },
              onPageFinished: (String url) {
                tab.metadata['isLoading'] = false;
              },
              onWebResourceError: (WebResourceError error) {
                tab.metadata['error'] = error.description;
                tab.metadata['isLoading'] = false;
              },
            ),
          );
        
        _controllers[tab.id] = controller;
        
        // Load initial content if this is a new tab
        if (tab.metadata['currentUrl'] == null) {
          await controller.loadHtmlString(getWelcomePageHtml());
        }
      } catch (e) {
        tab.metadata['error'] = 'Failed to initialize WebView: $e';
        tab.metadata['isLoading'] = false;
        return null;
      }
    }
    
    return _controllers[tab.id];
  }

  String getWelcomePageHtml() {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="UTF-8">
      <style>
        body {
          font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
          background: #1e1e1e;
          color: #d4d4d4;
          padding: 40px;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
          min-height: 100vh;
          margin: 0;
        }
        h1 {
          color: #569cd6;
          margin-bottom: 20px;
        }
        .actions {
          display: flex;
          gap: 20px;
          margin-top: 30px;
        }
        button {
          background: #569cd6;
          color: white;
          border: none;
          padding: 12px 24px;
          border-radius: 4px;
          font-size: 14px;
          cursor: pointer;
          transition: background 0.2s;
        }
        button:hover {
          background: #4a8cc7;
        }
        .info {
          margin-top: 40px;
          padding: 20px;
          background: #2d2d30;
          border-radius: 4px;
          max-width: 600px;
        }
        code {
          background: #1e1e1e;
          padding: 2px 6px;
          border-radius: 3px;
          font-family: 'Consolas', 'Monaco', monospace;
        }
      </style>
    </head>
    <body>
      <h1>HTML Viewer</h1>
      <p>Welcome to the ViloTerm HTML Viewer!</p>
      <div class="info">
        <h3>Features:</h3>
        <ul>
          <li>View local HTML files</li>
          <li>Navigate to web URLs</li>
          <li>Full JavaScript support</li>
          <li>Developer tools integration</li>
        </ul>
        <p>Use the navigation bar above to enter a URL or open a local file.</p>
      </div>
    </body>
    </html>
    ''';
  }

  @override
  bool canHandle(String path) {
    if (path.isEmpty) return false;
    final lowerPath = path.toLowerCase();
    return supportedFileExtensions.any((ext) => lowerPath.endsWith(ext));
  }

  @override
  Future<TabModel> createTabForFile(String filePath) async {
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

  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    return HtmlContentWidget(
      tab: tab,
      provider: this,
    );
  }

  @override
  Future<void> saveContent(TabModel tab) async {
    // HTML content is read-only in the viewer
    // Nothing to save
  }

  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    return {
      'url': tab.metadata['currentUrl'],
      'filePath': tab.metadata['filePath'],
      'isLoading': tab.metadata['isLoading'] ?? false,
    };
  }

  @override
  Future<void> reloadContent(TabModel tab) async {
    // Throttle reload requests to prevent excessive reloading
    final lastReload = _lastReloadTimes[tab.id];
    if (lastReload != null) {
      final timeSinceLastReload = DateTime.now().difference(lastReload);
      if (timeSinceLastReload < _reloadThrottle) {
        return; // Skip reload if too soon
      }
    }
    
    final controller = await getOrCreateController(tab);
    if (controller != null) {
      await controller.reload();
    }
    
    final now = DateTime.now();
    tab.metadata['lastReload'] = now;
    _lastReloadTimes[tab.id] = now;
  }

  @override
  bool get supportsSearch => true;

  @override
  Future<List<SearchResult>> search(
    TabModel tab,
    String query,
    SearchOptions options,
  ) async {
    final content = tab.metadata['content'] as String?;
    if (content == null || content.isEmpty) return [];

    final results = <SearchResult>[];
    final searchQuery = options.caseSensitive ? query : query.toLowerCase();
    final searchContent = options.caseSensitive ? content : content.toLowerCase();

    int index = 0;
    while (index < searchContent.length) {
      final foundIndex = searchContent.indexOf(searchQuery, index);
      if (foundIndex == -1) break;

      // Extract surrounding context
      final start = (foundIndex - 50).clamp(0, content.length);
      final end = (foundIndex + query.length + 50).clamp(0, content.length);
      final context = content.substring(start, end);

      results.add(SearchResult(
        filePath: tab.metadata['filePath'] ?? '',
        line: _getLineNumber(content, foundIndex),
        column: _getColumnNumber(content, foundIndex),
        matchedText: content.substring(foundIndex, foundIndex + query.length),
        lineContent: context,
      ));

      index = foundIndex + 1;
    }

    return results;
  }

  int _getLineNumber(String content, int index) {
    return '\n'.allMatches(content.substring(0, index)).length + 1;
  }

  int _getColumnNumber(String content, int index) {
    final lastNewline = content.lastIndexOf('\n', index);
    return index - lastNewline;
  }

  @override
  Future<void> replace(
    TabModel tab,
    String searchPattern,
    String replacement,
    ReplaceOptions options,
  ) async {
    throw UnsupportedError('HTML content is not editable');
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    tab.metadata['currentUrl'] = state['currentUrl'];
    tab.metadata['canGoBack'] = state['canGoBack'] ?? false;
    tab.metadata['canGoForward'] = state['canGoForward'] ?? false;
    tab.metadata['history'] = state['history'] ?? [];
    tab.metadata['historyIndex'] = state['historyIndex'] ?? 0;
    tab.metadata['scrollPosition'] = state['scrollPosition'] ?? 0.0;
    tab.metadata['filePath'] = state['filePath'];
  }

  // Navigation methods
  Future<void> navigateToUrl(TabModel tab, String url) async {
    // Normalize URL
    String finalUrl = url.trim();
    if (finalUrl.isEmpty) return;
    
    // Add protocol if missing
    if (!finalUrl.startsWith('http://') && 
        !finalUrl.startsWith('https://') &&
        !finalUrl.startsWith('file://')) {
      finalUrl = 'https://$finalUrl';
    }

    // Validate URL
    try {
      final uri = Uri.parse(finalUrl);
      if (!uri.hasScheme) {
        throw FormatException('Invalid URL: missing scheme');
      }
    } catch (e) {
      tab.metadata['error'] = 'Invalid URL: $e';
      return;
    }

    tab.metadata['currentUrl'] = finalUrl;
    
    // Update history with max size limit
    final history = List<String>.from((tab.metadata['history'] as List?) ?? []);
    final historyIndex = tab.metadata['historyIndex'] as int? ?? -1;
    
    // Remove forward history if navigating from middle of history
    if (historyIndex >= 0 && historyIndex < history.length - 1) {
      history.removeRange(historyIndex + 1, history.length);
    }
    
    history.add(finalUrl);
    
    // Limit history size to prevent memory issues
    const maxHistorySize = 100;
    if (history.length > maxHistorySize) {
      history.removeAt(0);
    }
    
    tab.metadata['history'] = history;
    tab.metadata['historyIndex'] = history.length - 1;
    
    // Update navigation state
    tab.metadata['canGoBack'] = history.length > 1;
    tab.metadata['canGoForward'] = false;

    final controller = await getOrCreateController(tab);
    if (controller != null) {
      await controller.loadRequest(Uri.parse(finalUrl));
    }
  }

  Future<void> loadHtmlString(TabModel tab, String htmlContent) async {
    tab.metadata['content'] = htmlContent;
    tab.metadata['currentUrl'] = 'data:text/html;base64,${Uri.encodeComponent(htmlContent)}';
    
    final controller = await getOrCreateController(tab);
    if (controller != null) {
      await controller.loadHtmlString(htmlContent);
    }
  }

  Future<void> loadLocalFile(TabModel tab, String filePath) async {
    try {
      tab.metadata['filePath'] = filePath;
      tab.metadata['currentUrl'] = 'file://$filePath';
      
      final controller = await getOrCreateController(tab);
      if (controller != null) {
        await controller.loadRequest(Uri.parse('file://$filePath'));
      }
    } catch (e) {
      tab.metadata['error'] = 'File not found or cannot be loaded';
    }
  }

  bool canGoBack(TabModel tab) {
    return tab.metadata['canGoBack'] ?? false;
  }

  bool canGoForward(TabModel tab) {
    return tab.metadata['canGoForward'] ?? false;
  }

  Future<void> goBack(TabModel tab) async {
    if (!canGoBack(tab)) return;
    
    final history = tab.metadata['history'] as List? ?? [];
    final currentIndex = tab.metadata['historyIndex'] as int? ?? 0;
    
    if (currentIndex > 0) {
      final newIndex = currentIndex - 1;
      tab.metadata['historyIndex'] = newIndex;
      tab.metadata['currentUrl'] = history[newIndex];
      tab.metadata['canGoBack'] = newIndex > 0;
      tab.metadata['canGoForward'] = true;
      
      final controller = await getOrCreateController(tab);
      if (controller != null) {
        await controller.goBack();
      }
    }
  }

  Future<void> goForward(TabModel tab) async {
    if (!canGoForward(tab)) return;
    
    final history = tab.metadata['history'] as List? ?? [];
    final currentIndex = tab.metadata['historyIndex'] as int? ?? 0;
    
    if (currentIndex < history.length - 1) {
      final newIndex = currentIndex + 1;
      tab.metadata['historyIndex'] = newIndex;
      tab.metadata['currentUrl'] = history[newIndex];
      tab.metadata['canGoBack'] = true;
      tab.metadata['canGoForward'] = newIndex < history.length - 1;
      
      final controller = await getOrCreateController(tab);
      if (controller != null) {
        await controller.goForward();
      }
    }
  }

  Future<void> reload(TabModel tab) async {
    tab.metadata['lastReload'] = DateTime.now();
    final controller = await getOrCreateController(tab);
    if (controller != null) {
      await controller.reload();
    }
  }

  bool hasController(String tabId) {
    return _controllers.containsKey(tabId);
  }

  Future<void> disposeController(String tabId) async {
    _controllers.remove(tabId);
  }
}