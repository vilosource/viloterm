import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/html_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/plugins/plugin_manager.dart';
import 'dart:io';
import '../helpers/test_app.dart';

void main() {
  group('HTML Content Provider Integration', () {
    late ServiceLocator serviceLocator;
    late PluginManager pluginManager;
    late HtmlContentProvider htmlProvider;

    setUp(() async {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
      htmlProvider = HtmlContentProvider();

      // Register services
      serviceLocator.registerSingleton<PluginManager>(pluginManager);

      // Initialize plugin manager and register HTML provider
      pluginManager.registerPlugin(htmlProvider);
      await pluginManager.loadAllPlugins();
    });

    tearDown(() async {
      await pluginManager.dispose();
      serviceLocator.reset();
    });

    group('Plugin Registration', () {
      test('should be registered with plugin manager', () {
        final providers = pluginManager.getPluginsOfType<HtmlContentProvider>();
        expect(providers, contains(htmlProvider));
      });

      test('should be discoverable by plugin ID', () {
        final provider = pluginManager.getPlugin('html-provider');
        expect(provider, equals(htmlProvider));
      });

      test('should handle HTML file extensions', () {
        expect(htmlProvider.canHandle('test.html'), true);
        expect(htmlProvider.canHandle('test.htm'), true);
        expect(htmlProvider.canHandle('test.txt'), false);
      });
    });

    group('Content Creation Integration', () {
      testWidgets('should integrate with main app', (tester) async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: htmlProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify HTML viewer renders
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
      });

      testWidgets('should handle theme context properly', (tester) async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        // Test with dark theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.dark(),
            home: Material(
              child: htmlProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);

        // Test with light theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.light(),
            home: Material(
              child: htmlProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      });
    });

    group('File Handling Integration', () {
      test('should create tab for HTML file', () async {
        final htmlTab = await htmlProvider.createTabForFile('/test/file.html');
        
        expect(htmlTab.contentType, 'html');
        expect(htmlTab.title, 'file.html');
        expect(htmlTab.metadata['filePath'], '/test/file.html');
      });

      test('should load local HTML file', () async {
        // Create a temporary HTML file
        final tempDir = await Directory.systemTemp.createTemp('html_test');
        final htmlFile = File('${tempDir.path}/test.html');
        await htmlFile.writeAsString('<html><body>Test Content</body></html>');

        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        await htmlProvider.loadLocalFile(tab, htmlFile.path);
        
        expect(tab.metadata['content'], contains('Test Content'));
        expect(tab.metadata['currentUrl'], 'file://${htmlFile.path}');

        // Cleanup
        await tempDir.delete(recursive: true);
      });

      test('should handle non-existent file gracefully', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'missing.html',
          contentType: 'html',
        );

        await htmlProvider.loadLocalFile(tab, '/nonexistent/file.html');
        
        expect(tab.metadata['error'], isNotNull);
        expect(tab.metadata['error'], contains('not found'));
      });
    });

    group('Navigation Integration', () {
      test('should navigate to URL', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        await htmlProvider.navigateToUrl(tab, 'https://example.com');
        
        expect(tab.metadata['currentUrl'], 'https://example.com');
        expect(tab.metadata['history'], contains('https://example.com'));
      });

      test('should maintain navigation history', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Browser',
          contentType: 'html',
        );

        await htmlProvider.navigateToUrl(tab, 'https://google.com');
        await htmlProvider.navigateToUrl(tab, 'https://example.com');
        await htmlProvider.navigateToUrl(tab, 'https://github.com');
        
        expect(tab.metadata['history'], hasLength(3));
        expect(htmlProvider.canGoBack(tab), true);
        
        await htmlProvider.goBack(tab);
        expect(tab.metadata['currentUrl'], 'https://example.com');
        
        await htmlProvider.goBack(tab);
        expect(tab.metadata['currentUrl'], 'https://google.com');
        
        expect(htmlProvider.canGoForward(tab), true);
        
        await htmlProvider.goForward(tab);
        expect(tab.metadata['currentUrl'], 'https://example.com');
      });

      test('should load HTML string content', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'Custom HTML',
          contentType: 'html',
        );

        const htmlContent = '''
          <html>
            <head><title>Test</title></head>
            <body><h1>Hello World</h1></body>
          </html>
        ''';

        await htmlProvider.loadHtmlString(tab, htmlContent);
        
        expect(tab.metadata['content'], htmlContent);
        expect(tab.metadata['currentUrl'], startsWith('data:text/html'));
      });
    });

    group('State Persistence Integration', () {
      test('should persist and restore state', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'test.html',
          contentType: 'html',
        );

        // Set up navigation state
        await htmlProvider.navigateToUrl(tab, 'https://google.com');
        await htmlProvider.navigateToUrl(tab, 'https://example.com');
        tab.metadata['scrollPosition'] = 150.0;

        // Serialize state
        final state = await htmlProvider.serializeState(tab);
        expect(state, isNotEmpty);
        expect(state['currentUrl'], 'https://example.com');
        expect(state['history'], hasLength(2));
        expect(state['scrollPosition'], 150.0);

        // Create new tab and restore state
        final newTab = TabModel(
          id: 'html-2',
          title: 'restored.html',
          contentType: 'html',
        );

        await htmlProvider.restoreState(newTab, state);
        
        expect(newTab.metadata['currentUrl'], 'https://example.com');
        expect(newTab.metadata['history'], hasLength(2));
        expect(newTab.metadata['scrollPosition'], 150.0);
        expect(htmlProvider.canGoBack(newTab), true);
      });

      test('should handle app lifecycle events', () async {
        await htmlProvider.initialize();
        expect(htmlProvider.isInitialized, true);

        await htmlProvider.dispose();
        expect(htmlProvider.isDisposed, true);
      });
    });

    group('Search Integration', () {
      test('should search HTML content', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'searchable.html',
          contentType: 'html',
          metadata: {
            'content': '''
              <html>
                <body>
                  <h1>Welcome to ViloTerm</h1>
                  <p>This is a test paragraph with some content.</p>
                  <p>Another paragraph with ViloTerm mentioned.</p>
                </body>
              </html>
            ''',
          },
        );

        final results = await htmlProvider.search(
          tab,
          'ViloTerm',
          const SearchOptions(caseSensitive: false),
        );
        
        expect(results, hasLength(2));
        expect(results[0].matchedText, contains('ViloTerm'));
        expect(results[1].matchedText, contains('ViloTerm'));
      });

      test('should perform case-sensitive search', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'case.html',
          contentType: 'html',
          metadata: {
            'content': '<html><body>Test test TEST</body></html>',
          },
        );

        final results = await htmlProvider.search(
          tab,
          'Test',
          const SearchOptions(caseSensitive: true),
        );
        
        expect(results, hasLength(1));
        expect(results[0].matchedText, 'Test');
      });
    });

    group('Performance Integration', () {
      testWidgets('should render within performance budget', (tester) async {
        final tab = TabModel(
          id: 'html-1',
          title: 'performance.html',
          contentType: 'html',
        );

        final stopwatch = Stopwatch()..start();

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: htmlProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        stopwatch.stop();

        // Should render quickly
        expect(stopwatch.elapsedMilliseconds, lessThan(500));
      });

      test('should handle multiple tabs efficiently', () async {
        final tabs = List.generate(10, (i) => TabModel(
          id: 'html-$i',
          title: 'tab$i.html',
          contentType: 'html',
        ));

        for (final tab in tabs) {
          await htmlProvider.getOrCreateController(tab);
        }

        // All controllers should be created
        for (final tab in tabs) {
          expect(htmlProvider.hasController(tab.id), true);
        }

        // Dispose all
        await htmlProvider.dispose();
        
        for (final tab in tabs) {
          expect(htmlProvider.hasController(tab.id), false);
        }
      });
    });

    group('Error Recovery Integration', () {
      test('should recover from load failures', () async {
        final tab = TabModel(
          id: 'html-1',
          title: 'error.html',
          contentType: 'html',
        );

        // Try to load invalid file
        await htmlProvider.loadLocalFile(tab, '/invalid/path.html');
        expect(tab.metadata['error'], isNotNull);

        // Clear error and load valid content
        tab.metadata['error'] = null;
        await htmlProvider.loadHtmlString(tab, '<html><body>Valid</body></html>');
        
        expect(tab.metadata['error'], isNull);
        expect(tab.metadata['content'], contains('Valid'));
      });

      testWidgets('should handle widget build errors gracefully', (tester) async {
        final tab = TabModel(
          id: 'html-1',
          title: 'error.html',
          contentType: 'html',
          metadata: {
            'error': 'Test error',
          },
        );

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: Builder(
                builder: (context) {
                  try {
                    return htmlProvider.buildContent(context, tab);
                  } catch (e) {
                    return Text('Error: $e');
                  }
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should show error state
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      });
    });

    group('Multi-Instance Behavior', () {
      test('should support multiple HTML tabs', () async {
        final tab1 = TabModel(
          id: 'html-1',
          title: 'tab1.html',
          contentType: 'html',
        );

        final tab2 = TabModel(
          id: 'html-2',
          title: 'tab2.html',
          contentType: 'html',
        );

        await htmlProvider.navigateToUrl(tab1, 'https://google.com');
        await htmlProvider.navigateToUrl(tab2, 'https://github.com');

        expect(tab1.metadata['currentUrl'], 'https://google.com');
        expect(tab2.metadata['currentUrl'], 'https://github.com');

        // Each tab should have independent history
        expect(tab1.metadata['history'], isNot(equals(tab2.metadata['history'])));
      });

      test('should handle concurrent navigation', () async {
        final futures = <Future>[];
        
        for (int i = 0; i < 5; i++) {
          final tab = TabModel(
            id: 'html-$i',
            title: 'tab$i.html',
            contentType: 'html',
          );
          
          futures.add(htmlProvider.navigateToUrl(tab, 'https://example$i.com'));
        }

        await Future.wait(futures);
        
        // All navigations should complete
        expect(futures, hasLength(5));
      });
    });
  });
}