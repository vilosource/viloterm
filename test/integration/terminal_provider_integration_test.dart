import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/plugins/plugin_manager.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:xterm/xterm.dart';
import '../helpers/test_app.dart';

void main() {
  group('Terminal Content Provider Integration', () {
    late ServiceLocator serviceLocator;
    late PluginManager pluginManager;
    late TerminalContentProvider terminalProvider;

    setUp(() async {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
      terminalProvider = TerminalContentProvider();

      // Register services
      serviceLocator.registerSingleton<PluginManager>(pluginManager);

      // Initialize plugin manager and register terminal provider
      pluginManager.registerPlugin(terminalProvider);
      await pluginManager.loadAllPlugins();
    });

    tearDown(() async {
      await pluginManager.dispose();
      serviceLocator.reset();
    });

    group('Plugin Registration', () {
      test('should be registered with plugin manager', () {
        final providers = pluginManager.getPluginsOfType<TerminalContentProvider>();
        expect(providers, contains(terminalProvider));
      });

      test('should be discoverable by plugin ID', () {
        final provider = pluginManager.getPlugin('terminal-provider');
        expect(provider, equals(terminalProvider));
      });

      test('should not handle file extensions', () {
        expect(terminalProvider.canHandle('test.txt'), false);
        expect(terminalProvider.canHandle('test.sh'), false);
      });
    });

    group('Terminal Creation Integration', () {
      testWidgets('should integrate with main app', (tester) async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: terminalProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify terminal renders
        expect(find.byType(TerminalView), findsOneWidget);
        expect(find.text('Local Terminal'), findsOneWidget);
      });

      testWidgets('should handle theme context properly', (tester) async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );

        // Test with dark theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.dark(),
            home: Material(
              child: terminalProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(TerminalView), findsOneWidget);

        // Test with light theme
        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            theme: ThemeData.light(),
            home: Material(
              child: terminalProvider.buildContent(
                tester.element(find.byType(Material)),
                tab,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(TerminalView), findsOneWidget);
      });
    });

    group('Multi-Terminal Management', () {
      test('should handle multiple terminal tabs', () async {
        final tab1 = await terminalProvider.createNewTerminalTab();
        final tab2 = await terminalProvider.createNewTerminalTab();
        
        expect(tab1.id, isNot(equals(tab2.id)));
        expect(tab1.title, contains('Terminal'));
        expect(tab2.title, contains('Terminal'));
        
        final terminal1 = await terminalProvider.getOrCreateTerminal(tab1);
        final terminal2 = await terminalProvider.getOrCreateTerminal(tab2);
        
        expect(terminal1, isNot(equals(terminal2)));
      });

      test('should maintain independent terminal states', () async {
        final tab1 = await terminalProvider.createNewTerminalTab();
        final tab2 = await terminalProvider.createNewTerminalTab();
        
        await terminalProvider.writeToTerminal(tab1, 'Tab 1 content');
        await terminalProvider.writeToTerminal(tab2, 'Tab 2 content');
        
        expect(tab1.metadata['lastWrite'], 'Tab 1 content');
        expect(tab2.metadata['lastWrite'], 'Tab 2 content');
      });

      test('should handle concurrent terminal operations', () async {
        final futures = <Future>[];
        
        for (int i = 0; i < 5; i++) {
          final tab = await terminalProvider.createNewTerminalTab();
          futures.add(terminalProvider.getOrCreateTerminal(tab));
        }
        
        final terminals = await Future.wait(futures);
        
        expect(terminals, hasLength(5));
        expect(terminals.every((t) => t != null), true);
      });
    });

    group('SSH Connection Integration', () {
      test('should create SSH tab with connection info', () async {
        final sshTab = await terminalProvider.createSSHTab(
          host: '192.168.1.100',
          port: 22,
          username: 'testuser',
        );
        
        expect(sshTab.contentType, 'terminal');
        expect(sshTab.metadata['type'], 'ssh');
        expect(sshTab.metadata['host'], '192.168.1.100');
        expect(sshTab.metadata['port'], 22);
        expect(sshTab.metadata['username'], 'testuser');
      });

      test('should handle SSH connection lifecycle', () async {
        final sshTab = await terminalProvider.createSSHTab(
          host: 'test.example.com',
          port: 22,
          username: 'user',
        );
        
        expect(sshTab.metadata['connectionStatus'], isNull);
        
        // Simulate connection attempt
        await terminalProvider.connectSSH(sshTab);
        expect(sshTab.metadata['connectionStatus'], isNotNull);
        
        // Simulate disconnect
        await terminalProvider.disconnectSSH(sshTab);
        expect(sshTab.metadata['connectionStatus'], 'disconnected');
      });

      test('should validate SSH parameters', () {
        expect(
          terminalProvider.validateSSHConnection(
            host: 'valid.host.com',
            port: 22,
            username: 'user',
          ),
          true,
        );
        
        expect(
          terminalProvider.validateSSHConnection(
            host: '',
            port: 22,
            username: 'user',
          ),
          false,
        );
      });
    });

    group('Command History Integration', () {
      test('should maintain command history per tab', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        
        await terminalProvider.handleCommand(tab, 'ls -la');
        await terminalProvider.handleCommand(tab, 'pwd');
        await terminalProvider.handleCommand(tab, 'echo test');
        
        final history = terminalProvider.getCommandHistory(tab);
        
        expect(history, hasLength(3));
        expect(history, contains('ls -la'));
        expect(history, contains('pwd'));
        expect(history, contains('echo test'));
      });

      test('should limit command history size', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        
        // Add many commands
        for (int i = 0; i < 150; i++) {
          await terminalProvider.handleCommand(tab, 'command $i');
        }
        
        final history = terminalProvider.getCommandHistory(tab);
        
        // Should limit to 100 entries
        expect(history.length, lessThanOrEqualTo(100));
        expect(history.last, contains('command 149'));
      });

      test('should handle history navigation', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        
        await terminalProvider.handleCommand(tab, 'first');
        await terminalProvider.handleCommand(tab, 'second');
        await terminalProvider.handleCommand(tab, 'third');
        
        // Navigate up in history
        final previous = await terminalProvider.getPreviousCommand(tab);
        expect(previous, 'third');
        
        final previous2 = await terminalProvider.getPreviousCommand(tab);
        expect(previous2, 'second');
        
        // Navigate down in history
        final next = await terminalProvider.getNextCommand(tab);
        expect(next, 'third');
      });
    });

    group('Search Integration', () {
      test('should search across terminal buffer', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': '''
\$ ls -la
total 48
drwxr-xr-x  6 user user 4096 Jan 1 12:00 .
drwxr-xr-x 10 user user 4096 Jan 1 11:00 ..
-rw-r--r--  1 user user  220 Jan 1 10:00 .bashrc
\$ echo "Hello World"
Hello World
\$ pwd
/home/user/project
            ''',
          },
        );
        
        final results = await terminalProvider.search(
          tab,
          'user',
          const SearchOptions(),
        );
        
        expect(results.length, greaterThan(0));
        expect(results.every((r) => r.matchedText.contains('user')), true);
      });

      test('should handle case-sensitive search', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': 'Hello WORLD hello world',
          },
        );
        
        final caseSensitiveResults = await terminalProvider.search(
          tab,
          'hello',
          const SearchOptions(caseSensitive: true),
        );
        
        expect(caseSensitiveResults.length, 1);
        
        final caseInsensitiveResults = await terminalProvider.search(
          tab,
          'hello',
          const SearchOptions(caseSensitive: false),
        );
        
        expect(caseInsensitiveResults.length, 2);
      });
    });

    group('State Persistence Integration', () {
      test('should persist and restore terminal state', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        
        // Set up terminal state
        await terminalProvider.writeToTerminal(tab, 'Test output');
        await terminalProvider.handleCommand(tab, 'ls');
        await terminalProvider.handleCommand(tab, 'pwd');
        tab.metadata['scrollPosition'] = 150.0;
        tab.metadata['cwd'] = '/home/user';
        
        // Serialize state
        final state = await terminalProvider.serializeState(tab);
        expect(state, isNotEmpty);
        expect(state['buffer'], contains('Test output'));
        expect(state['history'], contains('ls'));
        expect(state['scrollPosition'], 150.0);
        
        // Create new tab and restore state
        final newTab = await terminalProvider.createNewTerminalTab();
        await terminalProvider.restoreState(newTab, state);
        
        expect(newTab.metadata['buffer'], contains('Test output'));
        expect(newTab.metadata['history'], contains('ls'));
        expect(newTab.metadata['scrollPosition'], 150.0);
        expect(newTab.metadata['cwd'], '/home/user');
      });

      test('should handle app lifecycle events', () async {
        await terminalProvider.initialize();
        expect(terminalProvider.isInitialized, true);
        
        await terminalProvider.dispose();
        expect(terminalProvider.isDisposed, true);
      });
    });

    group('Clipboard Integration', () {
      test('should copy terminal content', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': 'Terminal output text',
          },
        );
        
        final content = await terminalProvider.copyTerminalContent(tab);
        expect(content, 'Terminal output text');
      });

      test('should paste content to terminal', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        await terminalProvider.getOrCreateTerminal(tab);
        
        await terminalProvider.pasteToTerminal(tab, 'Pasted content');
        
        expect(tab.metadata['lastPaste'], 'Pasted content');
      });

      test('should copy selected text only', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': 'Full terminal buffer content',
            'selection': 'terminal buffer',
          },
        );
        
        final selected = await terminalProvider.copySelection(tab);
        expect(selected, 'terminal buffer');
      });
    });

    group('Performance Integration', () {
      testWidgets('should render within performance budget', (tester) async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );

        final stopwatch = Stopwatch()..start();

        await tester.pumpWidget(
          TestApp(
            serviceLocator: serviceLocator,
            home: Material(
              child: terminalProvider.buildContent(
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

      test('should handle rapid command input', () async {
        final tab = await terminalProvider.createNewTerminalTab();
        await terminalProvider.getOrCreateTerminal(tab);
        
        final stopwatch = Stopwatch()..start();
        
        for (int i = 0; i < 100; i++) {
          await terminalProvider.handleCommand(tab, 'echo $i');
        }
        
        stopwatch.stop();
        
        // Should handle 100 commands quickly
        expect(stopwatch.elapsedMilliseconds, lessThan(1000));
        
        final history = terminalProvider.getCommandHistory(tab);
        expect(history.length, 100);
      });
    });

    group('Error Recovery Integration', () {
      test('should recover from terminal creation failures', () async {
        final tab = TabModel(
          id: 'term-error',
          title: 'Terminal',
          contentType: 'terminal',
        );
        
        // Force error scenario
        tab.metadata['forceError'] = true;
        
        final terminal = await terminalProvider.getOrCreateTerminal(tab);
        expect(terminal, isNotNull);
        
        // Should be able to use terminal after recovery
        await terminalProvider.writeToTerminal(tab, 'Recovered');
        expect(tab.metadata['lastWrite'], 'Recovered');
      });

      testWidgets('should handle widget build errors gracefully', (tester) async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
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
                    return terminalProvider.buildContent(context, tab);
                  } catch (e) {
                    return Text('Error: $e');
                  }
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should handle error gracefully
        expect(find.byType(TerminalView), findsOneWidget);
      });

      test('should recover from SSH connection failures', () async {
        final sshTab = await terminalProvider.createSSHTab(
          host: 'invalid.host',
          port: 22,
          username: 'user',
        );
        
        // Connection should fail but not crash
        await terminalProvider.connectSSH(sshTab);
        
        expect(sshTab.metadata['connectionStatus'], isIn(['failed', 'disconnected']));
        
        // Should be able to retry
        sshTab.metadata['host'] = 'valid.host';
        await terminalProvider.connectSSH(sshTab);
        
        // Connection attempt should work
        expect(sshTab.metadata['connectionStatus'], isNotNull);
      });
    });

    group('Theme and Appearance Integration', () {
      test('should apply terminal theme correctly', () {
        final darkTheme = terminalProvider.getTerminalTheme(isDark: true);
        final lightTheme = terminalProvider.getTerminalTheme(isDark: false);
        
        expect(darkTheme.background, isNot(equals(lightTheme.background)));
        expect(darkTheme.foreground, isNot(equals(lightTheme.foreground)));
      });

      test('should persist font size preferences', () async {
        final tab1 = await terminalProvider.createNewTerminalTab();
        terminalProvider.setFontSize(16);
        
        expect(terminalProvider.fontSize, 16);
        
        // Font size should apply to new terminals
        final tab2 = await terminalProvider.createNewTerminalTab();
        expect(terminalProvider.fontSize, 16);
      });
    });
  });
}