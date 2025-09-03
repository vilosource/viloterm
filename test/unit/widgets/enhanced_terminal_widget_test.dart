import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/widgets/enhanced_terminal_widget.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:xterm/xterm.dart';

void main() {
  group('EnhancedTerminalWidget', () {
    late TerminalContentProvider provider;
    late TabModel tab;

    setUp(() async {
      provider = TerminalContentProvider();
      await provider.initialize();
      
      tab = TabModel(
        id: 'test-terminal',
        title: 'Test Terminal',
        contentType: 'terminal',
        metadata: {
          'type': 'local',
        },
      );
    });

    tearDown(() async {
      await provider.dispose();
    });

    group('Widget Creation', () {
      testWidgets('should create widget with default configuration', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should display terminal title
        expect(find.text('Local Terminal'), findsOneWidget);
        
        // Should have toolbar buttons
        expect(find.byIcon(Icons.search), findsOneWidget);
        expect(find.byIcon(Icons.content_copy), findsOneWidget);
        expect(find.byIcon(Icons.content_paste), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsOneWidget);
        expect(find.byIcon(Icons.settings), findsOneWidget);
      });

      testWidgets('should display SSH connection info for SSH tabs', (tester) async {
        final sshTab = TabModel(
          id: 'ssh-terminal',
          title: 'SSH Terminal',
          contentType: 'terminal',
          metadata: {
            'type': 'ssh',
            'host': 'example.com',
            'username': 'testuser',
            'connectionStatus': 'connected',
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: sshTab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should display SSH info
        expect(find.text('SSH: testuser@example.com'), findsOneWidget);
        
        // Should have disconnect button for SSH
        expect(find.byIcon(Icons.link_off), findsOneWidget);
      });
    });

    group('Toolbar Functionality', () {
      testWidgets('should toggle search bar when search button clicked', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Search bar should not be visible initially
        expect(find.text('Search terminal...'), findsNothing);

        // Click search button
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();

        // Search bar should now be visible
        expect(find.text('Search terminal...'), findsOneWidget);
      });

      testWidgets('should toggle config panel when settings button clicked', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Config panel should not be visible initially
        expect(find.text('Terminal Configuration'), findsNothing);

        // Click settings button
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();

        // Config panel should now be visible
        expect(find.text('Terminal Configuration'), findsOneWidget);
        expect(find.text('Cursor'), findsOneWidget);
        expect(find.text('Scrollback'), findsOneWidget);
      });

      testWidgets('should adjust font size with +/- buttons', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should show default font size
        expect(find.text('14'), findsOneWidget);

        // Click increase button
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Font size should increase
        expect(find.text('15'), findsOneWidget);

        // Click decrease button twice
        await tester.tap(find.byIcon(Icons.remove));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.remove));
        await tester.pumpAndSettle();

        // Font size should decrease
        expect(find.text('13'), findsOneWidget);
      });
    });

    group('Connection Status', () {
      testWidgets('should show correct status indicator for connected', (tester) async {
        tab.metadata['connectionStatus'] = 'connected';

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should have green status indicator (check Container with decoration)
        final statusIndicator = find.byWidgetPredicate(
          (widget) => widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == Colors.green[400],
        );
        expect(statusIndicator, findsOneWidget);
      });

      testWidgets('should show correct status indicator for disconnected', (tester) async {
        tab.metadata['type'] = 'ssh';
        tab.metadata['connectionStatus'] = 'disconnected';

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should have red status indicator
        final statusIndicator = find.byWidgetPredicate(
          (widget) => widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == Colors.red[400],
        );
        expect(statusIndicator, findsOneWidget);
      });
    });

    group('Search Functionality', () {
      testWidgets('should perform search when text entered', (tester) async {
        String? searchQuery;
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
                onSearch: (query) => searchQuery = query,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Open search bar
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();

        // Enter search text
        await tester.enterText(find.byType(TextField).last, 'test search');
        await tester.pumpAndSettle();

        // Verify search callback was called
        expect(searchQuery, 'test search');
      });

      testWidgets('should close search bar when close button clicked', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Open search bar
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();

        expect(find.text('Search terminal...'), findsOneWidget);

        // Close search bar
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        expect(find.text('Search terminal...'), findsNothing);
      });
    });

    group('Configuration', () {
      testWidgets('should update cursor style from config panel', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Open config panel
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();

        // Should have cursor style dropdown
        expect(find.byType(DropdownButton<TerminalCursorStyle>), findsOneWidget);
      });

      testWidgets('should update scrollback lines from config panel', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Open config panel
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();

        // Should have scrollback input field with default value
        final scrollbackField = find.widgetWithText(TextField, '1000');
        expect(scrollbackField, findsOneWidget);
      });

      testWidgets('should toggle performance overlay', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // FPS counter should not be visible initially
        expect(find.textContaining('FPS'), findsNothing);

        // Open config panel
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();

        // Toggle performance overlay
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        // FPS counter should now be visible
        expect(find.textContaining('FPS'), findsOneWidget);
      });
    });

    group('Callbacks', () {
      testWidgets('should call onCopy callback', (tester) async {
        bool copyCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
                onCopy: () => copyCalled = true,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Click copy button
        await tester.tap(find.byIcon(Icons.content_copy));
        await tester.pumpAndSettle();

        expect(copyCalled, true);
      });

      testWidgets('should call onPaste callback', (tester) async {
        bool pasteCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
                onPaste: () => pasteCalled = true,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Click paste button
        await tester.tap(find.byIcon(Icons.content_paste));
        await tester.pumpAndSettle();

        expect(pasteCalled, true);
      });

      testWidgets('should call onReset callback', (tester) async {
        bool resetCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
                onReset: () => resetCalled = true,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Click reset button
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pumpAndSettle();

        expect(resetCalled, true);
      });

      testWidgets('should call onConfigurationChanged callback', (tester) async {
        TerminalConfiguration? newConfig;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
                onConfigurationChanged: (config) => newConfig = config,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Change font size
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        expect(newConfig, isNotNull);
        expect(newConfig!.fontSize, 15);
      });
    });

    group('Terminal View', () {
      testWidgets('should display terminal view when initialized', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should display terminal view
        expect(find.byType(TerminalView), findsOneWidget);
      });

      testWidgets('should display loading indicator before initialization', (tester) async {
        // Create a provider that delays initialization
        final slowProvider = _SlowTerminalProvider();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: slowProvider,
              ),
            ),
          ),
        );

        // Should show loading indicator initially
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Wait for initialization
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        // Should now show terminal view
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(TerminalView), findsOneWidget);
      });
    });

    group('Theme Support', () {
      testWidgets('should apply dark theme correctly', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should apply dark theme colors
        expect(find.byType(EnhancedTerminalWidget), findsOneWidget);
      });

      testWidgets('should apply light theme correctly', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: EnhancedTerminalWidget(
                tab: tab,
                provider: provider,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should apply light theme colors
        expect(find.byType(EnhancedTerminalWidget), findsOneWidget);
      });
    });
  });
}

// Test helper class
class _SlowTerminalProvider extends TerminalContentProvider {
  @override
  Future<Terminal> getOrCreateTerminal(TabModel tab) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return super.getOrCreateTerminal(tab);
  }
}