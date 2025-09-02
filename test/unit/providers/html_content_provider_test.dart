import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/html_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import '../helpers/mocks/mock_content_providers.dart';

void main() {
  group('HtmlContentProvider', () {
    late HtmlContentProvider provider;
    late MockServiceLocator mockServiceLocator;

    setUp(() {
      mockServiceLocator = MockServiceLocator();
      provider = HtmlContentProvider();
    });

    group('Provider Identification', () {
      test('should have correct provider ID', () {
        expect(provider.providerId, 'html');
      });

      test('should have correct display name', () {
        expect(provider.displayName, 'HTML Viewer');
      });

      test('should have appropriate icon', () {
        expect(provider.icon, Icons.html);
      });
    });

    group('File Associations', () {
      test('should support HTML file extensions', () {
        expect(provider.supportedFileExtensions, contains('.html'));
        expect(provider.supportedFileExtensions, contains('.htm'));
      });

      test('should support HTML MIME types', () {
        expect(provider.supportedMimeTypes, contains('text/html'));
        expect(provider.supportedMimeTypes, contains('application/xhtml+xml'));
      });

      test('should handle HTML file paths', () {
        expect(provider.canHandle('/path/to/file.html'), true);
        expect(provider.canHandle('/path/to/file.htm'), true);
        expect(provider.canHandle('/path/to/file.HTML'), true);
        expect(provider.canHandle('/path/to/file.txt'), false);
        expect(provider.canHandle(''), false);
      });

      test('should create tab for HTML file', () async {
        final tab = await provider.createTabForFile('/path/to/test.html');
        
        expect(tab.contentType, 'html');
        expect(tab.title, 'test.html');
        expect(tab.metadata['filePath'], '/path/to/test.html');
      });
    });

    group('Capabilities', () {
      test('should have correct capabilities', () {
        final caps = provider.capabilities;
        
        expect(caps.editable, false);
        expect(caps.saveable, false);
        expect(caps.reloadable, true);
        expect(caps.searchable, true);
        expect(caps.printable, true);
        expect(caps.hasContextMenu, true);
      });

      test('should support search', () {
        expect(provider.supportsSearch, true);
      });

      test('should perform text search', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
          metadata: {
            'content': '<html><body>Hello World</body></html>',
          },
        );

        final results = await provider.search(
          tab,
          'Hello',
          const SearchOptions(caseSensitive: false),
        );

        expect(results, isNotEmpty);
        expect(results.first.matchedText, contains('Hello'));
      });

      test('should not support replace', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        expect(
          () async => await provider.replace(
            tab,
            'search',
            'replace',
            const ReplaceOptions(),
          ),
          throwsUnsupportedError,
        );
      });
    });

    group('Content Lifecycle', () {
      late TabModel htmlTab;

      setUp(() {
        htmlTab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
          metadata: {
            'filePath': '/path/to/test.html',
          },
        );
      });

      test('should build HTML content widget', () {
        final widget = provider.buildContent(
          MockBuildContext(),
          htmlTab,
        );

        expect(widget, isA<Widget>());
        expect(widget, isA<HtmlContentWidget>());
      });

      test('should handle reload content', () async {
        await provider.reloadContent(htmlTab);
        // Should complete without error
      });

      test('should serialize navigation state', () async {
        htmlTab.metadata['currentUrl'] = 'https://example.com';
        htmlTab.metadata['canGoBack'] = true;
        htmlTab.metadata['canGoForward'] = false;
        htmlTab.metadata['history'] = ['https://example.com'];
        
        final state = await provider.serializeState(htmlTab);
        
        expect(state, isA<Map<String, dynamic>>());
        expect(state['currentUrl'], 'https://example.com');
        expect(state['canGoBack'], true);
        expect(state['canGoForward'], false);
        expect(state['history'], isA<List>());
      });

      test('should restore navigation state', () async {
        final state = {
          'currentUrl': 'https://example.com',
          'canGoBack': true,
          'canGoForward': false,
          'history': ['https://google.com', 'https://example.com'],
          'scrollPosition': 100.0,
        };

        await provider.restoreState(htmlTab, state);
        
        expect(htmlTab.metadata['currentUrl'], 'https://example.com');
        expect(htmlTab.metadata['history'], hasLength(2));
        expect(htmlTab.metadata['scrollPosition'], 100.0);
      });
    });

    group('Navigation Features', () {
      late HtmlContentProvider provider;
      late TabModel tab;

      setUp(() {
        provider = HtmlContentProvider();
        tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );
      });

      test('should navigate to URL', () async {
        await provider.navigateToUrl(tab, 'https://example.com');
        
        expect(tab.metadata['currentUrl'], 'https://example.com');
        expect(tab.metadata['history'], contains('https://example.com'));
      });

      test('should add https:// to URLs without protocol', () async {
        await provider.navigateToUrl(tab, 'example.com');
        
        expect(tab.metadata['currentUrl'], 'https://example.com');
      });

      test('should load HTML string content', () async {
        const htmlContent = '<html><body>Test</body></html>';
        await provider.loadHtmlString(tab, htmlContent);
        
        expect(tab.metadata['content'], htmlContent);
        expect(tab.metadata['currentUrl'], startsWith('data:text/html'));
      });

      test('should load local file', () async {
        await provider.loadLocalFile(tab, '/path/to/file.html');
        
        expect(tab.metadata['filePath'], '/path/to/file.html');
        expect(tab.metadata['currentUrl'], 'file:///path/to/file.html');
      });

      test('should handle navigation history', () async {
        await provider.navigateToUrl(tab, 'https://google.com');
        await provider.navigateToUrl(tab, 'https://example.com');
        
        expect(provider.canGoBack(tab), true);
        expect(provider.canGoForward(tab), false);
        
        await provider.goBack(tab);
        expect(tab.metadata['currentUrl'], 'https://google.com');
        expect(provider.canGoForward(tab), true);
        
        await provider.goForward(tab);
        expect(tab.metadata['currentUrl'], 'https://example.com');
      });

      test('should reload current page', () async {
        await provider.navigateToUrl(tab, 'https://example.com');
        final urlBefore = tab.metadata['currentUrl'];
        
        await provider.reload(tab);
        
        expect(tab.metadata['currentUrl'], urlBefore);
        expect(tab.metadata['lastReload'], isA<DateTime>());
      });

      test('should generate welcome page HTML', () {
        final html = provider.getWelcomePageHtml();
        
        expect(html, contains('HTML Viewer'));
        expect(html, contains('ViloTerm'));
        expect(html, contains('<html>'));
        expect(html, contains('</html>'));
      });
    });

    group('WebView Controller Management', () {
      test('should create controller for tab', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        final controller = await provider.getOrCreateController(tab);
        
        expect(controller, isNotNull);
        expect(provider.hasController(tab.id), true);
      });

      test('should reuse existing controller', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        final controller1 = await provider.getOrCreateController(tab);
        final controller2 = await provider.getOrCreateController(tab);
        
        expect(identical(controller1, controller2), true);
      });

      test('should dispose controller', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        await provider.getOrCreateController(tab);
        expect(provider.hasController(tab.id), true);
        
        await provider.disposeController(tab.id);
        expect(provider.hasController(tab.id), false);
      });
    });

    group('Plugin Integration', () {
      test('should have correct plugin metadata', () {
        expect(provider.name, 'HTML Content Provider');
        expect(provider.version, '1.0.0');
        expect(provider.description, contains('HTML viewer'));
      });

      test('should initialize successfully', () async {
        await provider.initialize();
        expect(provider.isInitialized, true);
      });

      test('should dispose successfully', () async {
        await provider.initialize();
        await provider.dispose();
        expect(provider.isDisposed, true);
      });

      test('should handle multiple initialize calls', () async {
        await provider.initialize();
        await provider.initialize(); // Should not throw
        expect(provider.isInitialized, true);
      });

      test('should dispose all controllers on dispose', () async {
        final tab1 = TabModel(
          id: 'html-1',
          title: 'Tab 1',
          contentType: 'html',
        );
        final tab2 = TabModel(
          id: 'html-2',
          title: 'Tab 2',
          contentType: 'html',
        );

        await provider.getOrCreateController(tab1);
        await provider.getOrCreateController(tab2);
        
        expect(provider.hasController(tab1.id), true);
        expect(provider.hasController(tab2.id), true);
        
        await provider.dispose();
        
        expect(provider.hasController(tab1.id), false);
        expect(provider.hasController(tab2.id), false);
      });
    });

    group('Error Handling', () {
      test('should handle invalid file path', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        await provider.loadLocalFile(tab, '/nonexistent/file.html');
        
        expect(tab.metadata['error'], isNotNull);
        expect(tab.metadata['error'], contains('not found'));
      });

      test('should handle malformed URLs', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        await provider.navigateToUrl(tab, 'not a valid url');
        
        // Should attempt to fix it
        expect(tab.metadata['currentUrl'], 'https://not a valid url');
      });

      test('should handle search in empty content', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Empty',
          contentType: 'html',
        );

        final results = await provider.search(
          tab,
          'test',
          const SearchOptions(),
        );
        
        expect(results, isEmpty);
      });

      test('should handle navigation with empty history', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        expect(provider.canGoBack(tab), false);
        expect(provider.canGoForward(tab), false);
        
        await provider.goBack(tab); // Should not throw
        await provider.goForward(tab); // Should not throw
      });
    });

    group('Performance', () {
      test('should build widget quickly', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        final stopwatch = Stopwatch()..start();
        
        provider.buildContent(MockBuildContext(), tab);
        
        stopwatch.stop();
        expect(stopwatch.elapsedMilliseconds, lessThan(100));
      });

      test('should handle rapid navigation', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        final urls = List.generate(10, (i) => 'https://example$i.com');
        
        for (final url in urls) {
          await provider.navigateToUrl(tab, url);
        }
        
        expect(tab.metadata['history'], hasLength(10));
        expect(tab.metadata['currentUrl'], urls.last);
      });

      test('should search large content efficiently', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Large',
          contentType: 'html',
          metadata: {
            'content': List.generate(1000, (i) => '<p>Line $i with some text</p>').join('\n'),
          },
        );

        final stopwatch = Stopwatch()..start();
        
        final results = await provider.search(
          tab,
          'Line',
          const SearchOptions(),
        );
        
        stopwatch.stop();
        expect(stopwatch.elapsedMilliseconds, lessThan(500));
        expect(results, hasLength(1000));
      });
    });
  });
}

/// Mock build context for testing
BuildContext mockBuildContext() {
  return MockBuildContext();
}

/// Mock for HtmlContentWidget
class HtmlContentWidget extends StatelessWidget {
  final TabModel tab;

  const HtmlContentWidget({
    super.key,
    required this.tab,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Text('HTML Content for ${tab.title}'),
    );
  }
}