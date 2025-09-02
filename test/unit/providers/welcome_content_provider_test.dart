import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/welcome_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import '../helpers/mocks/mock_content_providers.dart';

void main() {
  group('WelcomeContentProvider', () {
    late WelcomeContentProvider provider;
    late MockServiceLocator mockServiceLocator;

    setUp(() {
      mockServiceLocator = MockServiceLocator();
      provider = WelcomeContentProvider();
    });

    group('Provider Identification', () {
      test('should have correct provider ID', () {
        expect(provider.providerId, 'welcome');
      });

      test('should have correct display name', () {
        expect(provider.displayName, 'Welcome');
      });

      test('should have appropriate icon', () {
        expect(provider.icon, Icons.home);
      });
    });

    group('File Associations', () {
      test('should not support any file extensions', () {
        expect(provider.supportedFileExtensions, isEmpty);
      });

      test('should not support any MIME types', () {
        expect(provider.supportedMimeTypes, isEmpty);
      });

      test('should not handle any file paths', () {
        expect(provider.canHandle('/path/to/file.txt'), false);
        expect(provider.canHandle('/path/to/file.html'), false);
        expect(provider.canHandle(''), false);
      });

      test('should throw when asked to create tab for file', () async {
        expect(
          () async => await provider.createTabForFile('/path/to/file.txt'),
          throwsUnsupportedError,
        );
      });
    });

    group('Capabilities', () {
      test('should have correct capabilities', () {
        final caps = provider.capabilities;
        
        expect(caps.editable, false);
        expect(caps.saveable, false);
        expect(caps.refreshable, true);
        expect(caps.searchable, false);
        expect(caps.printable, false);
        expect(caps.exportable, false);
      });

      test('should not support search', () {
        expect(provider.supportsSearch, false);
      });

      test('should throw when search attempted', () async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        expect(
          () async => await provider.search(tab, 'query', SearchOptions()),
          throwsUnsupportedError,
        );
      });

      test('should throw when replace attempted', () async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        expect(
          () async => await provider.replace(tab, 'search', 'replace', ReplaceOptions()),
          throwsUnsupportedError,
        );
      });
    });

    group('Content Lifecycle', () {
      late TabModel welcomeTab;

      setUp(() {
        welcomeTab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );
      });

      test('should build welcome content widget', () {
        final widget = provider.buildContent(
          mockBuildContext(),
          welcomeTab,
        );

        expect(widget, isA<Widget>());
        expect(widget, isA<WelcomeContentWidget>());
      });

      test('should handle save content (no-op)', () async {
        await provider.saveContent(welcomeTab);
        // No exception should be thrown
      });

      test('should handle reload content', () async {
        await provider.reloadContent(welcomeTab);
        // Should complete without error
      });

      test('should serialize empty state', () async {
        final state = await provider.serializeState(welcomeTab);
        
        expect(state, isA<Map<String, dynamic>>());
        expect(state['timestamp'], isA<String>());
        expect(state['version'], '1.0');
      });

      test('should restore state successfully', () async {
        final state = {
          'timestamp': DateTime.now().toIso8601String(),
          'version': '1.0',
        };

        await provider.restoreState(welcomeTab, state);
        // Should complete without error
      });

      test('should handle malformed state gracefully', () async {
        final malformedState = {
          'invalid': 'data',
        };

        await provider.restoreState(welcomeTab, malformedState);
        // Should not throw, should handle gracefully
      });
    });

    group('Welcome Actions', () {
      late WelcomeContentProvider provider;
      late TabModel tab;

      setUp(() {
        provider = WelcomeContentProvider();
        tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );
      });

      test('should create new terminal action', () async {
        final result = await provider.createNewTerminal();
        
        expect(result, isA<TabModel>());
        expect(result.contentType, 'terminal');
        expect(result.title, contains('Terminal'));
      });

      test('should open SSH connection action', () async {
        final result = await provider.openSshConnection('user@example.com');
        
        expect(result, isA<TabModel>());
        expect(result.contentType, 'terminal');
        expect(result.metadata['connectionType'], 'ssh');
        expect(result.metadata['host'], 'user@example.com');
      });

      test('should open HTML file action', () async {
        final result = await provider.openHtmlFile('/path/to/file.html');
        
        expect(result, isA<TabModel>());
        expect(result.contentType, 'html');
        expect(result.metadata['filePath'], '/path/to/file.html');
      });

      test('should open folder action', () async {
        final result = await provider.openFolder('/path/to/folder');
        
        expect(result, isA<TabModel>());
        expect(result.contentType, 'folder');
        expect(result.metadata['folderPath'], '/path/to/folder');
      });

      test('should get recent files', () async {
        final recentFiles = await provider.getRecentFiles();
        
        expect(recentFiles, isA<List<RecentFileItem>>());
        // Should return some mock recent files for testing
        expect(recentFiles, isNotEmpty);
      });

      test('should open recent file', () async {
        final recentItem = RecentFileItem(
          path: '/path/to/recent.html',
          type: 'html',
          lastOpened: DateTime.now(),
        );

        final result = await provider.openRecentFile(recentItem);
        
        expect(result, isA<TabModel>());
        expect(result.metadata['filePath'], '/path/to/recent.html');
      });
    });

    group('Plugin Integration', () {
      test('should have correct plugin metadata', () {
        expect(provider.name, 'Welcome Content Provider');
        expect(provider.version, '1.0.0');
        expect(provider.description, contains('Welcome screen'));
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

      test('should handle dispose before initialize', () async {
        await provider.dispose(); // Should not throw
        expect(provider.isDisposed, true);
      });
    });

    group('Widget Integration', () {
      testWidgets('should create welcome widget with all sections', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: provider.buildContent(tester.element(find.byType(Scaffold)), tab),
            ),
          ),
        );

        // Check for welcome title
        expect(find.text('Welcome to ViloTerm'), findsOneWidget);
        
        // Check for quick actions
        expect(find.text('Start'), findsOneWidget);
        expect(find.text('Open Terminal'), findsOneWidget);
        expect(find.text('SSH Connection'), findsOneWidget);
        expect(find.text('Open HTML File'), findsOneWidget);
        expect(find.text('Open Folder'), findsOneWidget);
        
        // Check for recent section
        expect(find.text('Recent'), findsOneWidget);
      });

      testWidgets('should handle action taps', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: provider.buildContent(tester.element(find.byType(Scaffold)), tab),
            ),
          ),
        );

        // Tap on "Open Terminal" action
        await tester.tap(find.text('Open Terminal'));
        await tester.pumpAndSettle();

        // Should trigger action (verified through integration testing)
      });

      testWidgets('should handle recent file taps', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: provider.buildContent(tester.element(find.byType(Scaffold)), tab),
            ),
          ),
        );

        // Should show recent files if any exist
        await tester.pumpAndSettle();
      });

      testWidgets('should respect theme changes', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        // Test with light theme
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: provider.buildContent(tester.element(find.byType(Scaffold)), tab),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Test with dark theme
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: provider.buildContent(tester.element(find.byType(Scaffold)), tab),
            ),
          ),
        );

        await tester.pumpAndSettle();
      });
    });

    group('Error Handling', () {
      test('should handle service locator failures', () async {
        mockServiceLocator.shouldThrow = true;
        
        // Actions should still work with fallback behavior
        final result = await provider.createNewTerminal();
        expect(result, isA<TabModel>());
      });

      test('should handle file system errors gracefully', () async {
        final result = await provider.openHtmlFile('/nonexistent/path.html');
        
        expect(result, isA<TabModel>());
        // Should create tab even if file doesn't exist initially
      });

      test('should handle invalid recent file data', () async {
        final invalidItem = RecentFileItem(
          path: '', // Invalid path
          type: 'unknown',
          lastOpened: DateTime.now(),
        );

        expect(
          () async => await provider.openRecentFile(invalidItem),
          throwsArgumentError,
        );
      });
    });

    group('Performance', () {
      test('should build widget quickly', () async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        final stopwatch = Stopwatch()..start();
        
        provider.buildContent(mockBuildContext(), tab);
        
        stopwatch.stop();
        expect(stopwatch.elapsedMilliseconds, lessThan(100));
      });

      test('should handle rapid state changes', () async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        final state = {'version': '1.0'};
        
        // Rapid state restore calls
        for (int i = 0; i < 10; i++) {
          await provider.restoreState(tab, state);
        }
        
        // Should complete without issues
      });

      test('should handle multiple concurrent actions', () async {
        final futures = <Future>[];
        
        // Launch multiple actions concurrently
        futures.add(provider.createNewTerminal());
        futures.add(provider.openHtmlFile('/test1.html'));
        futures.add(provider.openFolder('/test/folder'));
        futures.add(provider.getRecentFiles());
        
        final results = await Future.wait(futures);
        
        expect(results, hasLength(4));
        expect(results[0], isA<TabModel>()); // terminal
        expect(results[1], isA<TabModel>()); // html
        expect(results[2], isA<TabModel>()); // folder
        expect(results[3], isA<List<RecentFileItem>>()); // recent files
      });
    });
  });
}

/// Mock build context for testing
BuildContext mockBuildContext() {
  return _MockBuildContext();
}

class _MockBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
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
}

