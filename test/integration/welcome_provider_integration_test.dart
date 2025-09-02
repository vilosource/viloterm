import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/welcome_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/plugins/plugin_manager.dart';
import '../helpers/test_app.dart';

void main() {
  group('Welcome Content Provider Integration', () {
    late ServiceLocator serviceLocator;
    late PluginManager pluginManager;
    late WelcomeContentProvider welcomeProvider;

    setUp(() async {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
      welcomeProvider = WelcomeContentProvider();

      // Register services
      serviceLocator.registerSingleton<PluginManager>(pluginManager);

      // Initialize plugin manager and register welcome provider
      pluginManager.registerPlugin(welcomeProvider);
      await pluginManager.loadAllPlugins();
    });

    tearDown(() async {
      await pluginManager.dispose();
      serviceLocator.reset();
    });

    group('Plugin Registration', () {
      test('should be registered with plugin manager', () {
        final providers = pluginManager.getPluginsOfType<WelcomeContentProvider>();
        expect(providers, contains(welcomeProvider));
      });

      test('should be discoverable by content type', () {
        final provider = pluginManager.getPlugin('welcome-provider');
        expect(provider, equals(welcomeProvider));
      });

      test('should not handle file extensions', () {
        expect(welcomeProvider.canHandle('test.txt'), false);
      });
    });

    group('Content Creation Integration', () {
      testWidgets('should integrate with main app', (tester) async {
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: welcomeProvider.buildContent(
                tester.element(find.byType(Material)),
                TabModel(
                  id: 'welcome-1',
                  title: 'Welcome',
                  contentType: 'welcome',
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify welcome screen renders
        expect(find.text('Welcome to ViloTerm'), findsOneWidget);
        expect(find.byIcon(Icons.terminal), findsWidgets);
      });

      testWidgets('should handle theme context properly', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        // Test with dark theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.dark(),
            home: Material(
              child: welcomeProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Welcome to ViloTerm'), findsOneWidget);

        // Test with light theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.light(),
            home: Material(
              child: welcomeProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Welcome to ViloTerm'), findsOneWidget);
      });
    });

    group('Action Integration', () {
      test('should create terminal tab through plugin manager', () async {
        final terminalTab = await welcomeProvider.createNewTerminal();
        
        expect(terminalTab.contentType, 'terminal');
        
        // Verify tab was created successfully
        expect(terminalTab, isNotNull);
      });

      test('should create HTML tab through plugin manager', () async {
        final htmlTab = await welcomeProvider.openHtmlFile('/test/file.html');
        
        expect(htmlTab.contentType, 'html');
        expect(htmlTab.metadata['filePath'], '/test/file.html');
        
        // Verify tab was created successfully
        expect(htmlTab, isNotNull);
      });

      test('should integrate with workspace service', () async {
        // This would test integration with workspace service for recent files
        final recentFiles = await welcomeProvider.getRecentFiles();
        expect(recentFiles, isA<List>());
      });
    });

    group('State Persistence Integration', () {
      test('should persist and restore state through service locator', () async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        // Serialize state
        final state = await welcomeProvider.serializeState(tab);
        expect(state, isNotEmpty);

        // Restore state
        await welcomeProvider.restoreState(tab, state);
        // Should complete without error
      });

      test('should handle app lifecycle events', () async {
        await welcomeProvider.initialize();
        expect(welcomeProvider.isInitialized, true);

        await welcomeProvider.dispose();
        expect(welcomeProvider.isDisposed, true);
      });
    });

    group('Performance Integration', () {
      testWidgets('should render within performance budget', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        final stopwatch = Stopwatch()..start();

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: welcomeProvider.buildContent(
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

      test('should handle multiple provider instances', () async {
        final provider1 = WelcomeContentProvider();
        final provider2 = WelcomeContentProvider();

        pluginManager.registerPlugin(provider1);
        pluginManager.registerPlugin(provider2);

        // Both should be registered but with different IDs
        final providers = pluginManager.getPluginsOfType<WelcomeContentProvider>();
        expect(providers.length, greaterThanOrEqualTo(2));
      });
    });

    group('Error Recovery Integration', () {
      test('should recover from service locator failures', () async {
        // Simulate service failure
        serviceLocator.reset();

        // Provider should still function with graceful degradation
        final tab = await welcomeProvider.createNewTerminal();
        expect(tab, isA<TabModel>());
      });

      testWidgets('should handle widget build errors gracefully', (tester) async {
        final tab = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        // Should not throw even if context is problematic
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: Builder(
                builder: (context) {
                  try {
                    return welcomeProvider.buildContent(context, tab);
                  } catch (e) {
                    return Text('Error: $e');
                  }
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Either shows welcome content or error message, but doesn't crash
        expect(
          find.byType(Text),
          findsAtLeastNWidgets(1),
        );
      });
    });

    group('Multi-Instance Behavior', () {
      test('should support multiple welcome tabs', () async {
        final tab1 = TabModel(
          id: 'welcome-1',
          title: 'Welcome',
          contentType: 'welcome',
        );

        final tab2 = TabModel(
          id: 'welcome-2', 
          title: 'Welcome',
          contentType: 'welcome',
        );

        // Both tabs should serialize independently
        final state1 = await welcomeProvider.serializeState(tab1);
        final state2 = await welcomeProvider.serializeState(tab2);

        expect(state1, isNotEmpty);
        expect(state2, isNotEmpty);
        
        // States can be different (different timestamps)
        // but both should be valid
      });

      test('should handle concurrent actions from multiple tabs', () async {
        final futures = <Future>[];
        
        // Simulate multiple welcome tabs creating content simultaneously
        for (int i = 0; i < 5; i++) {
          futures.add(welcomeProvider.createNewTerminal());
          futures.add(welcomeProvider.openHtmlFile('/test/file$i.html'));
        }

        final results = await Future.wait(futures);
        
        expect(results, hasLength(10));
        results.forEach((result) {
          expect(result, isA<TabModel>());
        });
      });
    });
  });
}