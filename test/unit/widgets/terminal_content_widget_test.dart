import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/widgets/terminal_content_widget.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:xterm/xterm.dart';

void main() {
  group('TerminalContentWidget', () {
    late TerminalContentProvider provider;
    late TabModel tab;
    late TerminalContentWidget widget;

    setUp(() {
      provider = TerminalContentProvider();
      tab = TabModel(
        id: 'term-1',
        title: 'Terminal',
        contentType: 'terminal',
      );
      
      widget = TerminalContentWidget(
        tab: tab,
        provider: provider,
      );
    });

    testWidgets('should display terminal toolbar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check for toolbar elements
      expect(find.text('Local Terminal'), findsOneWidget);
      expect(find.byIcon(Icons.content_copy), findsOneWidget);
      expect(find.byIcon(Icons.content_paste), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('should display connection status indicator', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show green indicator for connected terminal
      expect(find.byIcon(Icons.circle), findsOneWidget);
    });

    testWidgets('should display terminal view', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(TerminalView), findsOneWidget);
    });

    testWidgets('should handle copy button tap', (tester) async {
      bool copyPressed = false;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        onCopy: () {
          copyPressed = true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.content_copy));
      await tester.pump();

      expect(copyPressed, true);
    });

    testWidgets('should handle paste button tap', (tester) async {
      bool pastePressed = false;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        onPaste: () {
          pastePressed = true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.content_paste));
      await tester.pump();

      expect(pastePressed, true);
    });

    testWidgets('should handle reset button tap', (tester) async {
      bool resetPressed = false;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        onReset: () {
          resetPressed = true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();

      expect(resetPressed, true);
    });

    testWidgets('should show SSH connection info for SSH tabs', (tester) async {
      tab.metadata['type'] = 'ssh';
      tab.metadata['host'] = '192.168.1.100';
      tab.metadata['username'] = 'testuser';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('SSH: testuser@192.168.1.100'), findsOneWidget);
    });

    testWidgets('should display disconnected state', (tester) async {
      tab.metadata['connectionStatus'] = 'disconnected';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show red indicator for disconnected
      final circle = tester.widget<Icon>(find.byIcon(Icons.circle));
      expect(circle.color, Colors.red[400]);
    });

    testWidgets('should display connecting state', (tester) async {
      tab.metadata['connectionStatus'] = 'connecting';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pump();

      // Should show yellow indicator for connecting
      final circle = tester.widget<Icon>(find.byIcon(Icons.circle));
      expect(circle.color, Colors.yellow[400]);
    });

    testWidgets('should show context menu on right-click', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Simulate right-click
      await tester.tapAt(
        const Offset(100, 100),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();

      // Context menu should appear
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
    });

    testWidgets('should handle context menu copy', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open context menu
      await tester.tapAt(
        const Offset(100, 100),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();

      // Tap copy
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      // Verify copy was triggered
      expect(find.text('Copied to clipboard'), findsOneWidget);
    });

    testWidgets('should apply dark theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Terminal should have dark background
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(TerminalContentWidget),
          matching: find.byType(Container),
        ).first,
      );
      expect(container.color, Colors.black);
    });

    testWidgets('should apply light theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Widget should render without errors
      expect(find.byType(TerminalContentWidget), findsOneWidget);
    });

    testWidgets('should show additional SSH controls', (tester) async {
      tab.metadata['type'] = 'ssh';
      tab.metadata['connectionStatus'] = 'connected';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show disconnect button for SSH
      expect(find.byIcon(Icons.link_off), findsOneWidget);
    });

    testWidgets('should handle disconnect button for SSH', (tester) async {
      tab.metadata['type'] = 'ssh';
      tab.metadata['connectionStatus'] = 'connected';
      
      bool disconnectPressed = false;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        onDisconnect: () {
          disconnectPressed = true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.link_off));
      await tester.pump();

      expect(disconnectPressed, true);
    });

    testWidgets('should show reconnect button when disconnected', (tester) async {
      tab.metadata['type'] = 'ssh';
      tab.metadata['connectionStatus'] = 'disconnected';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.refresh), findsOneWidget);
      expect(find.text('Reconnect'), findsOneWidget);
    });

    testWidgets('should handle font size controls', (tester) async {
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        showFontSizeControls: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show font size controls
      expect(find.byIcon(Icons.zoom_in), findsOneWidget);
      expect(find.byIcon(Icons.zoom_out), findsOneWidget);
    });

    testWidgets('should handle search functionality', (tester) async {
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        showSearchBar: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show search bar
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('should handle search input', (tester) async {
      String? searchQuery;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        showSearchBar: true,
        onSearch: (query) {
          searchQuery = query;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'test search');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(searchQuery, 'test search');
    });

    testWidgets('should display terminal title', (tester) async {
      tab.metadata['title'] = 'user@hostname:~/project';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('user@hostname:~/project'), findsOneWidget);
    });

    testWidgets('should handle terminal focus', (tester) async {
      bool focusRequested = false;
      
      final testWidget = TerminalContentWidget(
        tab: tab,
        provider: provider,
        onFocusRequest: () {
          focusRequested = true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: testWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap on terminal area to focus
      await tester.tap(find.byType(TerminalView));
      await tester.pump();

      expect(focusRequested, true);
    });
  });
}