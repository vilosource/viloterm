import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../core/models/tab_model.dart';
import '../providers/html_content_provider.dart';

/// Widget for displaying HTML content with navigation controls
/// 
/// Provides a browser-like interface with back/forward navigation,
/// URL bar, and error handling.
class HtmlContentWidget extends StatefulWidget {
  final TabModel tab;
  final HtmlContentProvider provider;
  final VoidCallback? onNavigateBack;
  final VoidCallback? onNavigateForward;
  final VoidCallback? onRefresh;
  final VoidCallback? onHome;
  final VoidCallback? onOpenFile;
  final VoidCallback? onRetry;
  final Function(String)? onUrlSubmitted;

  const HtmlContentWidget({
    super.key,
    required this.tab,
    required this.provider,
    this.onNavigateBack,
    this.onNavigateForward,
    this.onRefresh,
    this.onHome,
    this.onOpenFile,
    this.onRetry,
    this.onUrlSubmitted,
  });

  @override
  State<HtmlContentWidget> createState() => _HtmlContentWidgetState();
}

class _HtmlContentWidgetState extends State<HtmlContentWidget> {
  late TextEditingController _urlController;
  WebViewController? _controller;
  bool _isInitialized = false;
  bool _isLoadingController = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.tab.metadata['currentUrl'] as String? ?? '',
    );
    _initializeWebView();
  }

  Future<void> _initializeWebView() async {
    if (_isLoadingController) return; // Prevent duplicate initialization
    
    setState(() {
      _isLoadingController = true;
    });
    
    try {
      _controller = await widget.provider.getOrCreateController(widget.tab);
      
      // Check if controller was successfully created (null on Linux)
      if (_controller != null) {
        // Load initial content
        if (widget.tab.metadata['content'] == null && 
            widget.tab.metadata['currentUrl'] == null) {
          final welcomeHtml = widget.provider.getWelcomePageHtml();
          widget.tab.metadata['content'] = welcomeHtml;
          await _controller!.loadHtmlString(welcomeHtml);
        }
      }
      
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isLoadingController = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          widget.tab.metadata['error'] = 'Failed to initialize WebView: $e';
          _isLoadingController = false;
        });
      }
    }
  }

  @override
  void didUpdateWidget(HtmlContentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tab.metadata['currentUrl'] != oldWidget.tab.metadata['currentUrl']) {
      _urlController.text = widget.tab.metadata['currentUrl'] as String? ?? '';
    }
  }

  Future<void> _handleBack() async {
    if (widget.onNavigateBack != null) {
      widget.onNavigateBack!();
    } else {
      await widget.provider.goBack(widget.tab);
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleForward() async {
    if (widget.onNavigateForward != null) {
      widget.onNavigateForward!();
    } else {
      await widget.provider.goForward(widget.tab);
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleRefresh() async {
    if (widget.onRefresh != null) {
      widget.onRefresh!();
    } else {
      setState(() {
        widget.tab.metadata['isLoading'] = true;
      });
      await widget.provider.reload(widget.tab);
      if (mounted) {
        setState(() {
          widget.tab.metadata['isLoading'] = false;
        });
      }
    }
  }

  Future<void> _handleHome() async {
    if (widget.onHome != null) {
      widget.onHome!();
    } else {
      setState(() {
        widget.tab.metadata['isLoading'] = true;
      });
      await widget.provider.loadHtmlString(
        widget.tab,
        widget.provider.getWelcomePageHtml(),
      );
      if (mounted) {
        setState(() {
          widget.tab.metadata['isLoading'] = false;
        });
      }
    }
  }

  Future<void> _handleOpenFile() async {
    if (widget.onOpenFile != null) {
      widget.onOpenFile!();
    } else {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['html', 'htm'],
      );

      if (result != null && result.files.single.path != null) {
        await widget.provider.loadLocalFile(widget.tab, result.files.single.path!);
        setState(() {});
      }
    }
  }

  Future<void> _handleUrlSubmit(String url) async {
    if (widget.onUrlSubmitted != null) {
      widget.onUrlSubmitted!(url);
    } else {
      await widget.provider.navigateToUrl(widget.tab, url);
      setState(() {});
    }
  }

  void _handleRetry() {
    if (widget.onRetry != null) {
      widget.onRetry!();
    } else {
      widget.tab.metadata['error'] = null;
      _handleRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLoading = widget.tab.metadata['isLoading'] ?? false;
    final error = widget.tab.metadata['error'] as String?;
    final canGoBack = widget.tab.metadata['canGoBack'] ?? false;
    final canGoForward = widget.tab.metadata['canGoForward'] ?? false;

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
                onPressed: canGoBack ? () => _handleBack() : null,
                tooltip: 'Back',
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward, size: 18),
                onPressed: canGoForward ? () => _handleForward() : null,
                tooltip: 'Forward',
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: isLoading ? null : () => _handleRefresh(),
                tooltip: 'Refresh',
              ),
              IconButton(
                icon: const Icon(Icons.home, size: 18),
                onPressed: isLoading ? null : () => _handleHome(),
                tooltip: 'Home',
              ),
              IconButton(
                icon: const Icon(Icons.folder_open, size: 18),
                onPressed: isLoading ? null : () => _handleOpenFile(),
                tooltip: 'Open File',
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
                  onSubmitted: _handleUrlSubmit,
                ),
              ),
            ],
          ),
        ),

        // Loading indicator
        if (isLoading)
          LinearProgressIndicator(
            minHeight: 2,
            color: theme.colorScheme.primary,
          ),

        // Content area
        Expanded(
          child: error != null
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
                        error,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _handleRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _isInitialized
                  ? _controller != null
                      ? WebViewWidget(controller: _controller!)
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.web,
                                size: 64,
                                color: theme.colorScheme.onSurface.withOpacity(0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'WebView not supported on this platform',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'HTML content viewing is not available on Linux desktop',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                  : const Center(child: CircularProgressIndicator()),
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