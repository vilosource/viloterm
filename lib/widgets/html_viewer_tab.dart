import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class HtmlViewerTab extends StatefulWidget {
  final String tabId;
  final String? filePath;

  const HtmlViewerTab({
    super.key,
    required this.tabId,
    this.filePath,
  });

  @override
  State<HtmlViewerTab> createState() => _HtmlViewerTabState();
}

class _HtmlViewerTabState extends State<HtmlViewerTab> {
  WebViewController? _controller;
  String? _currentUrl;
  bool _isLoading = true;
  String? _errorMessage;
  final TextEditingController _urlController = TextEditingController();
  bool _isWebViewSupported = true;

  @override
  void initState() {
    super.initState();
    _checkPlatformSupport();
    if (_isWebViewSupported) {
      _initializeWebView();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = 'WebView is not supported on this platform (Linux Desktop)';
      });
    }
  }

  void _checkPlatformSupport() {
    // WebView is not supported on Linux desktop
    if (defaultTargetPlatform == TargetPlatform.linux) {
      _isWebViewSupported = false;
    }
  }

  void _initializeWebView() {
    if (!_isWebViewSupported) return;
    
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _currentUrl = url;
              _urlController.text = url;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            setState(() {
              _isLoading = false;
              _errorMessage = error.description;
            });
          },
        ),
      );

    // Load initial content
    if (widget.filePath != null) {
      _loadLocalFile(widget.filePath!);
    } else {
      _loadWelcomePage();
    }
  }

  void _loadWelcomePage() {
    const html = '''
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
    
    _controller?.loadHtmlString(html);
  }

  void _loadLocalFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final content = await file.readAsString();
        _controller?.loadHtmlString(content);
        setState(() {
          _currentUrl = 'file://$path';
          _urlController.text = _currentUrl!;
        });
      } else {
        setState(() {
          _errorMessage = 'File not found: $path';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading file: $e';
      });
    }
  }

  void _navigateToUrl(String url) {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    _controller?.loadRequest(Uri.parse(url));
  }

  Future<void> _openFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm'],
    );

    if (result != null && result.files.single.path != null) {
      _loadLocalFile(result.files.single.path!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Navigation Bar
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withOpacity(0.5),
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.surfaceVariant,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              // Navigation buttons
              IconButton(
                icon: const Icon(Icons.arrow_back, size: 18),
                onPressed: _controller != null ? () => _controller!.goBack() : null,
                tooltip: 'Back',
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward, size: 18),
                onPressed: _controller != null ? () => _controller!.goForward() : null,
                tooltip: 'Forward',
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: _controller != null ? () => _controller!.reload() : null,
                tooltip: 'Refresh',
              ),
              
              const SizedBox(width: 8),
              
              // URL Bar
              Expanded(
                child: TextField(
                  controller: _urlController,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter URL or file path',
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Icon(
                      Icons.language,
                      size: 16,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  onSubmitted: _navigateToUrl,
                ),
              ),
              
              const SizedBox(width: 8),
              
              // Action buttons
              IconButton(
                icon: const Icon(Icons.folder_open, size: 18),
                onPressed: _openFile,
                tooltip: 'Open File',
              ),
              IconButton(
                icon: const Icon(Icons.home, size: 18),
                onPressed: _loadWelcomePage,
                tooltip: 'Home',
              ),
            ],
          ),
        ),
        
        // Loading indicator
        if (_isLoading)
          LinearProgressIndicator(
            minHeight: 2,
            color: theme.colorScheme.primary,
          ),
        
        // WebView or Error
        Expanded(
          child: _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Failed to load page',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _errorMessage = null;
                          });
                          _controller?.reload();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _controller != null 
                  ? WebViewWidget(controller: _controller!)
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.browser_not_supported,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'WebView Not Supported',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'WebView is not available on Linux Desktop',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }
}