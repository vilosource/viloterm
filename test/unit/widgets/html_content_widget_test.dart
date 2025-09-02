import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/widgets/html_content_widget.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/providers/html_content_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  group('HtmlContentWidget', () {
    late HtmlContentProvider provider;
    late TabModel tab;
    late HtmlContentWidget widget;

    setUp(() {
      provider = HtmlContentProvider();
      tab = TabModel(
        id: 'html-1',
        title: 'test.html',
        contentType: 'html',
        metadata: {
          'filePath': '/path/to/test.html',
        },
      );
      
      widget = HtmlContentWidget(
        tab: tab,
        provider: provider,
      );
    });

    testWidgets('should display navigation bar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check for navigation buttons
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
      expect(find.byIcon(Icons.home), findsOneWidget);
      expect(find.byIcon(Icons.folder_open), findsOneWidget);
    });

    testWidgets('should display URL bar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Enter URL or file path'), findsOneWidget);
    });

    testWidgets('should show loading indicator when loading', (tester) async {
      tab.metadata['isLoading'] = true;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('should display error state', (tester) async {
      tab.metadata['error'] = 'Failed to load page';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Failed to load page'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('should handle back navigation tap', (tester) async {
      bool backPressed = false;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onNavigateBack: () {
          backPressed = true;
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

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();

      expect(backPressed, true);
    });

    testWidgets('should handle forward navigation tap', (tester) async {
      bool forwardPressed = false;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onNavigateForward: () {
          forwardPressed = true;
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

      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pump();

      expect(forwardPressed, true);
    });

    testWidgets('should handle refresh tap', (tester) async {
      bool refreshPressed = false;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onRefresh: () {
          refreshPressed = true;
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

      expect(refreshPressed, true);
    });

    testWidgets('should handle home tap', (tester) async {
      bool homePressed = false;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onHome: () {
          homePressed = true;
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

      await tester.tap(find.byIcon(Icons.home));
      await tester.pump();

      expect(homePressed, true);
    });

    testWidgets('should handle URL submission', (tester) async {
      String? submittedUrl;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onUrlSubmitted: (url) {
          submittedUrl = url;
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

      await tester.enterText(find.byType(TextField), 'example.com');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submittedUrl, 'example.com');
    });

    testWidgets('should display WebView when content loaded', (tester) async {
      tab.metadata['content'] = '<html><body>Test</body></html>';
      tab.metadata['error'] = null;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(WebViewWidget), findsOneWidget);
    });

    testWidgets('should update URL bar with current URL', (tester) async {
      tab.metadata['currentUrl'] = 'https://example.com';
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, 'https://example.com');
    });

    testWidgets('should disable back button when cannot go back', (tester) async {
      tab.metadata['canGoBack'] = false;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      final backButton = tester.widget<IconButton>(
        find.byIcon(Icons.arrow_back),
      );
      expect(backButton.onPressed, isNull);
    });

    testWidgets('should disable forward button when cannot go forward', (tester) async {
      tab.metadata['canGoForward'] = false;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: widget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      final forwardButton = tester.widget<IconButton>(
        find.byIcon(Icons.arrow_forward),
      );
      expect(forwardButton.onPressed, isNull);
    });

    testWidgets('should handle retry button on error', (tester) async {
      bool retryPressed = false;
      tab.metadata['error'] = 'Failed to load';
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onRetry: () {
          retryPressed = true;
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

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retryPressed, true);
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
      expect(find.byType(HtmlContentWidget), findsOneWidget);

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

      expect(find.byType(HtmlContentWidget), findsOneWidget);
    });

    testWidgets('should handle file picker tap', (tester) async {
      bool filePickerPressed = false;
      
      final testWidget = HtmlContentWidget(
        tab: tab,
        provider: provider,
        onOpenFile: () {
          filePickerPressed = true;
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

      await tester.tap(find.byIcon(Icons.folder_open));
      await tester.pump();

      expect(filePickerPressed, true);
    });

    testWidgets('should show welcome page initially', (tester) async {
      final newTab = TabModel(
        id: 'html-new',
        title: 'New Tab',
        contentType: 'html',
      );
      
      final newWidget = HtmlContentWidget(
        tab: newTab,
        provider: provider,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: newWidget,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should load welcome page content
      expect(newTab.metadata['content'], contains('HTML Viewer'));
      expect(newTab.metadata['content'], contains('ViloTerm'));
    });
  });
}