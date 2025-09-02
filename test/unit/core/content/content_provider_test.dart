import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:viloterm/core/content/content_provider.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/content_state.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:viloterm/core/services/interfaces/tab_manager.dart';
import '../../../helpers/mocks/mock_content_providers.dart';

void main() {
  group('ContentProvider Base Class', () {
    late MockContentProvider provider;
    late TabModel testTab;

    setUp(() {
      provider = MockContentProvider(
        providerId: 'test-provider',
        displayName: 'Test Provider',
        icon: Icons.text_fields,
      );
      testTab = TabModel(
        id: 'tab-1',
        title: 'Test Tab',
        contentType: 'test',
      );
    });

    test('should have provider identification', () {
      expect(provider.providerId, equals('test-provider'));
      expect(provider.displayName, equals('Test Provider'));
      expect(provider.icon, equals(Icons.text_fields));
    });

    test('should identify supported file types', () {
      provider.supportedFileExtensions = ['.txt', '.log'];

      expect(provider.canHandle('test.txt'), isTrue);
      expect(provider.canHandle('debug.log'), isTrue);
      expect(provider.canHandle('image.png'), isFalse);
    });

    test('should handle mime types', () {
      provider.supportedMimeTypes = ['text/plain', 'text/html'];

      expect(provider.canHandleMimeType('text/plain'), isTrue);
      expect(provider.canHandleMimeType('text/html'), isTrue);
      expect(provider.canHandleMimeType('image/png'), isFalse);
    });

    test('should create tab for supported file', () async {
      provider.supportedFileExtensions = ['.txt'];
      final tab = await provider.createTabForFile('/path/to/file.txt');

      expect(tab.title, equals('file.txt'));
      expect(tab.metadata['filePath'], equals('/path/to/file.txt'));
      expect(tab.contentType, equals(provider.providerId));
    });

    test('should throw when creating tab for unsupported file', () async {
      provider.supportedFileExtensions = ['.txt'];

      expect(
        () => provider.createTabForFile('/path/to/image.png'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('should build content widget', () {
      final context = MockBuildContext();
      final widget = provider.buildContent(context, testTab);

      expect(widget, isA<Widget>());
    });

    test('should serialize and restore state', () async {
      final originalState = {
        'scrollPosition': 100,
        'cursorPosition': {'line': 10, 'column': 5},
        'customData': 'test',
      };

      testTab.metadata['state'] = originalState;
      final serialized = await provider.serializeState(testTab);

      final newTab = TabModel(
        id: 'tab-2',
        title: 'New Tab',
        contentType: 'test',
      );
      await provider.restoreState(newTab, serialized);

      expect(newTab.metadata['state'], equals(originalState));
    });

    test('should handle save content', () async {
      testTab.metadata['filePath'] = '/path/to/file.txt';
      testTab.metadata['content'] = 'Modified content';

      await provider.saveContent(testTab);

      expect(provider.lastSavedContent, equals('Modified content'));
      expect(provider.lastSavedPath, equals('/path/to/file.txt'));
    });

    test('should handle reload content', () async {
      testTab.metadata['filePath'] = '/path/to/file.txt';

      await provider.reloadContent(testTab);

      expect(provider.reloadCount, equals(1));
      expect(testTab.metadata['content'], isNotNull);
    });

    test('should expose capabilities', () {
      provider.capabilities = const ContentCapabilities(
        editable: true,
        searchable: true,
        saveable: true,
      );

      expect(provider.capabilities.editable, isTrue);
      expect(provider.capabilities.searchable, isTrue);
      expect(provider.capabilities.saveable, isTrue);
      expect(provider.capabilities.printable, isFalse);
    });

    test('should support search when capable', () async {
      provider.capabilities = const ContentCapabilities(searchable: true);
      testTab.metadata['content'] = 'Hello World\nTest Content\nHello Again';

      final results = await provider.search(
        testTab,
        'Hello',
        const SearchOptions(),
      );

      expect(results, hasLength(2));
      expect(results[0].matchedText, equals('Hello'));
      expect(results[0].line, equals(1));
      expect(results[1].line, equals(3));
    });

    test('should support replace when capable', () async {
      provider.capabilities = const ContentCapabilities(
        editable: true,
        searchable: true,
      );
      testTab.metadata['content'] = 'Hello World';

      await provider.replace(
        testTab,
        'Hello',
        'Hi',
        const ReplaceOptions(),
      );

      expect(testTab.metadata['content'], equals('Hi World'));
    });

    test('should throw when search not supported', () {
      provider.capabilities = const ContentCapabilities(searchable: false);

      expect(
        () => provider.search(testTab, 'query', const SearchOptions()),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });

  group('ContentCapabilities', () {
    test('should have default values', () {
      const capabilities = ContentCapabilities();

      expect(capabilities.editable, isFalse);
      expect(capabilities.searchable, isFalse);
      expect(capabilities.printable, isFalse);
      expect(capabilities.saveable, isFalse);
      expect(capabilities.reloadable, isFalse);
      expect(capabilities.hasContextMenu, isFalse);
      expect(capabilities.supportsSplitView, isFalse);
    });

    test('should create with custom values', () {
      const capabilities = ContentCapabilities(
        editable: true,
        searchable: true,
        saveable: true,
        hasContextMenu: true,
      );

      expect(capabilities.editable, isTrue);
      expect(capabilities.searchable, isTrue);
      expect(capabilities.saveable, isTrue);
      expect(capabilities.hasContextMenu, isTrue);
      expect(capabilities.printable, isFalse);
    });
  });

  group('Content Events and Integration', () {
    late MockContentProvider provider;
    late TabModel tab;

    setUp(() {
      provider = MockContentProvider(
        providerId: 'event-provider',
        displayName: 'Event Provider',
        icon: Icons.event,
      );
      tab = TabModel(
        id: 'tab-1',
        title: 'Event Tab',
        contentType: 'event-provider',
      );
    });

    test('should emit content changed events', () async {
      final events = <ContentChangedEvent>[];
      provider.contentChanges.listen(events.add);

      tab.metadata['content'] = 'Initial';
      provider.notifyContentChanged(tab, 'Initial');

      tab.metadata['content'] = 'Modified';
      provider.notifyContentChanged(tab, 'Modified');

      await Future.delayed(const Duration(milliseconds: 10));

      expect(events, hasLength(2));
      expect(events[0].content, equals('Initial'));
      expect(events[1].content, equals('Modified'));
    });

    test('should emit save state changes', () async {
      final states = <bool>[];
      provider.saveStateChanges.listen(states.add);

      provider.markAsModified(tab);
      await provider.saveContent(tab);

      await Future.delayed(const Duration(milliseconds: 10));

      expect(states, equals([true, false]));
    });

    test('should handle focus and blur events', () async {
      final focusEvents = <String>[];
      provider.focusChanges.listen((event) {
        focusEvents.add(event.hasFocus ? 'focus' : 'blur');
      });

      provider.handleFocus(tab);
      provider.handleBlur(tab);

      await Future.delayed(const Duration(milliseconds: 10));

      expect(focusEvents, equals(['focus', 'blur']));
    });

    test('should report errors', () async {
      final errors = <ContentError>[];
      provider.errors.listen(errors.add);

      provider.reportError(
        tab,
        'Failed to save',
        Exception('IO Error'),
      );

      await Future.delayed(const Duration(milliseconds: 10));

      expect(errors, hasLength(1));
      expect(errors[0].message, equals('Failed to save'));
      expect(errors[0].error, isA<Exception>());
    });
  });
}