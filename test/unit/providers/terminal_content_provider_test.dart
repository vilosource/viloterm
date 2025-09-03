import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:xterm/xterm.dart';
import '../helpers/mocks/mock_content_providers.dart';

void main() {
  group('TerminalContentProvider', () {
    late TerminalContentProvider provider;
    late MockServiceLocator mockServiceLocator;

    setUp(() {
      mockServiceLocator = MockServiceLocator();
      provider = TerminalContentProvider();
    });

    tearDown(() async {
      await provider.dispose();
    });

    group('Provider Identification', () {
      test('should have correct provider ID', () {
        expect(provider.providerId, 'terminal');
      });

      test('should have correct display name', () {
        expect(provider.displayName, 'Terminal');
      });

      test('should have appropriate icon', () {
        expect(provider.icon, Icons.terminal);
      });

      test('should have correct plugin metadata', () {
        expect(provider.name, 'Terminal Content Provider');
        expect(provider.version, '1.0.0');
        expect(provider.description, contains('terminal emulator'));
      });
    });

    group('Capabilities', () {
      test('should have correct capabilities', () {
        final caps = provider.capabilities;
        
        expect(caps.editable, true); // Can input commands
        expect(caps.saveable, false); // Terminal sessions not saveable
        expect(caps.reloadable, true); // Can restart terminal
        expect(caps.searchable, true); // Can search terminal output
        expect(caps.printable, false); // Terminal printing not supported
        expect(caps.hasContextMenu, true); // Has copy/paste menu
      });

      test('should support search', () {
        expect(provider.supportsSearch, true);
      });

      test('should not support file associations', () {
        expect(provider.supportedFileExtensions, isEmpty);
        expect(provider.supportedMimeTypes, isEmpty);
      });
    });

    group('Terminal Management', () {
      late TabModel terminalTab;

      setUp(() {
        terminalTab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
      });

      test('should create terminal instance for tab', () async {
        final terminal = await provider.getOrCreateTerminal(terminalTab);
        
        expect(terminal, isNotNull);
        expect(terminal, isA<Terminal>());
        expect(provider.hasTerminal(terminalTab.id), true);
      });

      test('should reuse existing terminal for same tab', () async {
        final terminal1 = await provider.getOrCreateTerminal(terminalTab);
        final terminal2 = await provider.getOrCreateTerminal(terminalTab);
        
        expect(identical(terminal1, terminal2), true);
      });

      test('should dispose terminal', () async {
        await provider.getOrCreateTerminal(terminalTab);
        expect(provider.hasTerminal(terminalTab.id), true);
        
        await provider.disposeTerminal(terminalTab.id);
        expect(provider.hasTerminal(terminalTab.id), false);
      });

      test('should handle multiple terminals', () async {
        final tab1 = TabModel(
          id: 'term-1',
          title: 'Terminal 1',
          contentType: 'terminal',
        );
        final tab2 = TabModel(
          id: 'term-2',
          title: 'Terminal 2',
          contentType: 'terminal',
        );

        final terminal1 = await provider.getOrCreateTerminal(tab1);
        final terminal2 = await provider.getOrCreateTerminal(tab2);
        
        expect(terminal1, isNot(equals(terminal2)));
        expect(provider.hasTerminal(tab1.id), true);
        expect(provider.hasTerminal(tab2.id), true);
      });
    });

    group('Tab Creation', () {
      test('should create new terminal tab', () async {
        final tab = await provider.createNewTerminalTab();
        
        expect(tab.contentType, 'terminal');
        expect(tab.title, contains('Terminal'));
        expect(tab.metadata['type'], 'local');
      });

      test('should create SSH connection tab', () async {
        final tab = await provider.createSSHTab(
          host: '192.168.1.100',
          port: 22,
          username: 'user',
        );
        
        expect(tab.contentType, 'terminal');
        expect(tab.title, contains('SSH'));
        expect(tab.metadata['type'], 'ssh');
        expect(tab.metadata['host'], '192.168.1.100');
        expect(tab.metadata['port'], 22);
        expect(tab.metadata['username'], 'user');
      });

      test('should not handle file paths', () {
        expect(provider.canHandle('/path/to/file.txt'), false);
        expect(provider.canHandle(''), false);
      });

      test('should throw on createTabForFile', () {
        expect(
          () async => await provider.createTabForFile('/path/to/file'),
          throwsUnsupportedError,
        );
      });
    });

    group('Terminal Operations', () {
      late TabModel terminalTab;
      late Terminal terminal;

      setUp(() async {
        terminalTab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
        terminal = await provider.getOrCreateTerminal(terminalTab);
      });

      test('should write to terminal', () async {
        await provider.writeToTerminal(terminalTab, 'Hello World');
        
        // Terminal should have received the text
        expect(terminalTab.metadata['lastWrite'], 'Hello World');
      });

      test('should clear terminal', () async {
        await provider.writeToTerminal(terminalTab, 'Some text');
        await provider.clearTerminal(terminalTab);
        
        // Terminal should be cleared
        expect(terminalTab.metadata['cleared'], true);
      });

      test('should reset terminal', () async {
        await provider.writeToTerminal(terminalTab, 'Some text');
        await provider.resetTerminal(terminalTab);
        
        // Terminal should be reset with welcome message
        expect(terminalTab.metadata['reset'], true);
      });

      test('should handle command input', () async {
        await provider.handleCommand(terminalTab, 'help');
        
        expect(terminalTab.metadata['lastCommand'], 'help');
      });

      test('should maintain command history', () async {
        await provider.handleCommand(terminalTab, 'ls');
        await provider.handleCommand(terminalTab, 'pwd');
        await provider.handleCommand(terminalTab, 'echo test');
        
        final history = provider.getCommandHistory(terminalTab);
        expect(history, contains('ls'));
        expect(history, contains('pwd'));
        expect(history, contains('echo test'));
      });
    });

    group('Search Functionality', () {
      late TabModel terminalTab;

      setUp(() async {
        terminalTab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': '''
Welcome to ViloTerm Terminal
\$ ls
file1.txt file2.txt
\$ echo "Hello World"
Hello World
\$ pwd
/home/user
            ''',
          },
        );
      });

      test('should search terminal buffer', () async {
        final results = await provider.search(
          terminalTab,
          'Hello',
          const SearchOptions(caseSensitive: false),
        );
        
        expect(results, isNotEmpty);
        expect(results.first.matchedText, contains('Hello'));
      });

      test('should perform case-sensitive search', () async {
        final results = await provider.search(
          terminalTab,
          'hello',
          const SearchOptions(caseSensitive: true),
        );
        
        expect(results, isEmpty);
      });

      test('should find multiple matches', () async {
        final results = await provider.search(
          terminalTab,
          'file',
          const SearchOptions(),
        );
        
        expect(results.length, 2);
      });

      test('should not support replace', () {
        expect(
          () async => await provider.replace(
            terminalTab,
            'search',
            'replace',
            const ReplaceOptions(),
          ),
          throwsUnsupportedError,
        );
      });
    });

    group('Clipboard Operations', () {
      late TabModel terminalTab;

      setUp(() {
        terminalTab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
          metadata: {
            'buffer': 'Terminal content here',
          },
        );
      });

      test('should copy terminal content', () async {
        final content = await provider.copyTerminalContent(terminalTab);
        
        expect(content, 'Terminal content here');
      });

      test('should paste to terminal', () async {
        await provider.pasteToTerminal(terminalTab, 'Pasted text');
        
        expect(terminalTab.metadata['lastPaste'], 'Pasted text');
      });

      test('should copy selected text', () async {
        terminalTab.metadata['selection'] = 'Selected text';
        
        final content = await provider.copySelection(terminalTab);
        
        expect(content, 'Selected text');
      });
    });

    group('State Management', () {
      late TabModel terminalTab;

      setUp(() async {
        terminalTab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
        await provider.getOrCreateTerminal(terminalTab);
      });

      test('should serialize terminal state', () async {
        terminalTab.metadata['buffer'] = 'Terminal output';
        terminalTab.metadata['cwd'] = '/home/user';
        terminalTab.metadata['history'] = ['ls', 'pwd'];
        
        final state = await provider.serializeState(terminalTab);
        
        expect(state['buffer'], 'Terminal output');
        expect(state['cwd'], '/home/user');
        expect(state['history'], isA<List>());
      });

      test('should restore terminal state', () async {
        final state = {
          'buffer': 'Restored output',
          'cwd': '/home/restored',
          'history': ['cmd1', 'cmd2'],
          'scrollPosition': 100,
        };
        
        await provider.restoreState(terminalTab, state);
        
        expect(terminalTab.metadata['buffer'], 'Restored output');
        expect(terminalTab.metadata['cwd'], '/home/restored');
        expect(terminalTab.metadata['history'], hasLength(2));
        expect(terminalTab.metadata['scrollPosition'], 100);
      });
    });

    group('Theme and Appearance', () {
      test('should get terminal theme', () {
        final theme = provider.getTerminalTheme(isDark: true);
        
        expect(theme, isNotNull);
        expect(theme.background, isNotNull);
        expect(theme.foreground, isNotNull);
        expect(theme.cursor, isNotNull);
      });

      test('should support font size adjustment', () {
        provider.setFontSize(14);
        expect(provider.fontSize, 14);
        
        provider.increaseFontSize();
        expect(provider.fontSize, 15);
        
        provider.decreaseFontSize();
        expect(provider.fontSize, 14);
      });

      test('should have font size limits', () {
        provider.setFontSize(8); // Minimum
        provider.decreaseFontSize();
        expect(provider.fontSize, 8); // Should not go below minimum
        
        provider.setFontSize(24); // Maximum
        provider.increaseFontSize();
        expect(provider.fontSize, 24); // Should not go above maximum
      });
    });

    group('SSH Connection', () {
      test('should validate SSH connection info', () {
        expect(
          provider.validateSSHConnection(
            host: '192.168.1.1',
            port: 22,
            username: 'user',
          ),
          true,
        );
        
        expect(
          provider.validateSSHConnection(
            host: '',
            port: 22,
            username: 'user',
          ),
          false,
        );
        
        expect(
          provider.validateSSHConnection(
            host: '192.168.1.1',
            port: -1,
            username: 'user',
          ),
          false,
        );
      });

      test('should create SSH session', () async {
        final tab = await provider.createSSHTab(
          host: '192.168.1.100',
          port: 22,
          username: 'testuser',
        );
        
        expect(tab.metadata['connectionStatus'], 'connecting');
        
        // Simulate connection
        await provider.connectSSH(tab);
        
        expect(tab.metadata['connectionStatus'], isIn(['connected', 'failed']));
      });

      test('should disconnect SSH session', () async {
        final tab = await provider.createSSHTab(
          host: '192.168.1.100',
          port: 22,
          username: 'testuser',
        );
        
        await provider.connectSSH(tab);
        await provider.disconnectSSH(tab);
        
        expect(tab.metadata['connectionStatus'], 'disconnected');
      });
    });

    group('Content Building', () {
      test('should build terminal widget', () {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
        
        final widget = provider.buildContent(
          MockBuildContext(),
          tab,
        );
        
        expect(widget, isA<Widget>());
      });

      test('should reload terminal content', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
        
        await provider.reloadContent(tab);
        
        expect(tab.metadata['reloaded'], true);
      });
    });

    group('Lifecycle Management', () {
      test('should initialize provider', () async {
        await provider.initialize();
        expect(provider.isInitialized, true);
      });

      test('should dispose all terminals on provider dispose', () async {
        final tab1 = await provider.createNewTerminalTab();
        final tab2 = await provider.createNewTerminalTab();
        
        await provider.getOrCreateTerminal(tab1);
        await provider.getOrCreateTerminal(tab2);
        
        expect(provider.hasTerminal(tab1.id), true);
        expect(provider.hasTerminal(tab2.id), true);
        
        await provider.dispose();
        
        expect(provider.hasTerminal(tab1.id), false);
        expect(provider.hasTerminal(tab2.id), false);
        expect(provider.isDisposed, true);
      });

      test('should handle multiple initialize calls', () async {
        await provider.initialize();
        await provider.initialize(); // Should not throw
        expect(provider.isInitialized, true);
      });
    });

    group('Error Handling', () {
      test('should handle terminal creation failure gracefully', () async {
        final tab = TabModel(
          id: 'term-error',
          title: 'Terminal',
          contentType: 'terminal',
        );
        
        // Force an error scenario
        tab.metadata['forceError'] = true;
        
        final terminal = await provider.getOrCreateTerminal(tab);
        expect(terminal, isNotNull); // Should still return a terminal
        expect(tab.metadata['error'], isNull); // Error handled gracefully
      });

      test('should handle invalid command gracefully', () async {
        final tab = TabModel(
          id: 'term-1',
          title: 'Terminal',
          contentType: 'terminal',
        );
        
        await provider.getOrCreateTerminal(tab);
        await provider.handleCommand(tab, null); // Invalid command
        
        // Should not throw, error handled
        expect(tab.metadata['error'], isNull);
      });
    });
  });
}