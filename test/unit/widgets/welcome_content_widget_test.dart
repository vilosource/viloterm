import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/widgets/welcome_content_widget.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/providers/welcome_content_provider.dart';

void main() {
  group('WelcomeContentWidget', () {
    late List<String> actionsCalled;
    late WelcomeContentWidget widget;

    setUp(() {
      actionsCalled = [];
      widget = WelcomeContentWidget(
        onNewTerminal: () async {
          actionsCalled.add('newTerminal');
          return TabModel(
            id: 'terminal-1',
            title: 'Terminal',
            contentType: 'terminal',
          );
        },
        onSshConnection: (host) async {
          actionsCalled.add('ssh:$host');
          return TabModel(
            id: 'ssh-1',
            title: 'SSH: $host',
            contentType: 'terminal',
          );
        },
        onOpenHtml: (path) async {
          actionsCalled.add('html:$path');
          return TabModel(
            id: 'html-1',
            title: 'File',
            contentType: 'html',
          );
        },
        onOpenFolder: (path) async {
          actionsCalled.add('folder:$path');
          return TabModel(
            id: 'folder-1',
            title: 'Folder',
            contentType: 'folder',
          );
        },
        onOpenRecent: (item) async {
          actionsCalled.add('recent:${item.path}');
          return TabModel(
            id: 'recent-1',
            title: 'Recent',
            contentType: item.type,
          );
        },
        getRecentFiles: () async => [
          RecentFileItem(
            path: '/test/file.html',
            type: 'html',
            lastOpened: DateTime.now(),
          ),
        ],
      );
    });

    testWidgets('should display welcome title and subtitle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Welcome to ViloTerm'), findsOneWidget);
      expect(find.text('A VSCode-like terminal and HTML viewer'), findsOneWidget);
    });

    testWidgets('should display start section with actions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Open Terminal'), findsOneWidget);
      expect(find.text('SSH Connection'), findsOneWidget);
      expect(find.text('Open HTML File'), findsOneWidget);
      expect(find.text('Open Folder'), findsOneWidget);
    });

    testWidgets('should display recent section', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      // Pump to load the FutureBuilder
      await tester.pump();
      
      // Wait for async operation
      await tester.pumpAndSettle();

      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('/test/file.html'), findsOneWidget);
    });

    testWidgets('should handle terminal action tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Terminal'));
      await tester.pumpAndSettle();

      expect(actionsCalled, contains('newTerminal'));
    });

    testWidgets('should handle SSH action tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('SSH Connection'));
      await tester.pumpAndSettle();

      expect(actionsCalled, contains('ssh:user@example.com'));
    });

    testWidgets('should handle HTML action tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Open HTML File'));
      await tester.pumpAndSettle();

      expect(actionsCalled, contains('html:/path/to/file.html'));
    });

    testWidgets('should handle folder action tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Folder'));
      await tester.pumpAndSettle();

      expect(actionsCalled, contains('folder:/path/to/folder'));
    });

    testWidgets('should handle recent file tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      // Wait for FutureBuilder to complete
      await tester.pump();
      await tester.pumpAndSettle();

      await tester.tap(find.text('/test/file.html'));
      await tester.pumpAndSettle();

      expect(actionsCalled, contains('recent:/test/file.html'));
    });

    testWidgets('should respect theme colors', (tester) async {
      final darkTheme = ThemeData.dark();
      
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Widget should render without errors with dark theme
      expect(find.text('Welcome to ViloTerm'), findsOneWidget);

      // Test with light theme
      final lightTheme = ThemeData.light();
      
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Welcome to ViloTerm'), findsOneWidget);
    });

    testWidgets('should be scrollable for small screens', (tester) async {
      // Set a small screen size
      tester.binding.window.physicalSizeTestValue = const Size(400, 600);
      tester.binding.window.devicePixelRatioTestValue = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should be able to scroll
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      
      // Reset window size
      addTearDown(tester.binding.window.clearPhysicalSizeTestValue);
    });

    testWidgets('should handle empty recent files gracefully', (tester) async {
      final emptyWidget = WelcomeContentWidget(
        onNewTerminal: () async => TabModel(
          id: 'terminal-1',
          title: 'Terminal',
          contentType: 'terminal',
        ),
        onSshConnection: (host) async => TabModel(
          id: 'ssh-1',
          title: 'SSH',
          contentType: 'terminal',
        ),
        onOpenHtml: (path) async => TabModel(
          id: 'html-1',
          title: 'HTML',
          contentType: 'html',
        ),
        onOpenFolder: (path) async => TabModel(
          id: 'folder-1',
          title: 'Folder',
          contentType: 'folder',
        ),
        onOpenRecent: (item) async => TabModel(
          id: 'recent-1',
          title: 'Recent',
          contentType: 'html',
        ),
        getRecentFiles: () async => [], // Empty list
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: emptyWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('No recent files'), findsOneWidget);
    });

    testWidgets('should handle loading state for recent files', (tester) async {
      bool shouldDelay = true;
      
      final delayedWidget = WelcomeContentWidget(
        onNewTerminal: () async => TabModel(
          id: 'terminal-1',
          title: 'Terminal',
          contentType: 'terminal',
        ),
        onSshConnection: (host) async => TabModel(
          id: 'ssh-1',
          title: 'SSH',
          contentType: 'terminal',
        ),
        onOpenHtml: (path) async => TabModel(
          id: 'html-1',
          title: 'HTML',
          contentType: 'html',
        ),
        onOpenFolder: (path) async => TabModel(
          id: 'folder-1',
          title: 'Folder',
          contentType: 'folder',
        ),
        onOpenRecent: (item) async => TabModel(
          id: 'recent-1',
          title: 'Recent',
          contentType: 'html',
        ),
        getRecentFiles: () async {
          if (shouldDelay) {
            await Future.delayed(const Duration(milliseconds: 100));
            shouldDelay = false;
          }
          return [
            RecentFileItem(
              path: '/delayed/file.html',
              type: 'html',
              lastOpened: DateTime.now(),
            ),
          ];
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: delayedWidget,
          ),
        ),
      );

      // Initially should show loading indicator
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // After loading completes
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('/delayed/file.html'), findsOneWidget);
    });

    testWidgets('should handle action errors gracefully', (tester) async {
      final errorWidget = WelcomeContentWidget(
        onNewTerminal: () async {
          throw Exception('Terminal creation failed');
        },
        onSshConnection: (host) async {
          throw Exception('SSH connection failed');
        },
        onOpenHtml: (path) async {
          throw Exception('HTML opening failed');
        },
        onOpenFolder: (path) async {
          throw Exception('Folder opening failed');
        },
        onOpenRecent: (item) async {
          throw Exception('Recent file opening failed');
        },
        getRecentFiles: () async => [
          RecentFileItem(
            path: '/error/file.html',
            type: 'html',
            lastOpened: DateTime.now(),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: errorWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Actions should not crash the app when they throw errors
      await tester.tap(find.text('Open Terminal'));
      await tester.pump();

      await tester.tap(find.text('SSH Connection'));
      await tester.pump();

      await tester.tap(find.text('Open HTML File'));
      await tester.pump();

      await tester.tap(find.text('Open Folder'));
      await tester.pump();

      await tester.tap(find.text('/error/file.html'));
      await tester.pump();

      // Widget should still be displayed without crashing
      expect(find.text('Welcome to ViloTerm'), findsOneWidget);
    });
  });
}