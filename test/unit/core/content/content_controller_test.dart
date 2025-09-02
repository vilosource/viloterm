import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/content/content_controller.dart';
import 'package:viloterm/core/content/models/content_state.dart';
import 'package:viloterm/core/services/interfaces/tab_manager.dart';
import '../../../helpers/mocks/mock_content_providers.dart';

void main() {
  group('ContentController Lifecycle', () {
    late MockContentController controller;
    late TabModel tab;

    setUp(() {
      tab = TabModel(id: 'tab-1', title: 'Test', contentType: 'test');
      controller = MockContentController(tab);
    });

    tearDown(() {
      controller.dispose();
    });

    test('should initialize with loading state', () {
      expect(controller.state.status, equals(ContentStatus.loading));
      expect(controller.state.hasUnsavedChanges, isFalse);
    });

    test('should manage lifecycle states correctly', () async {
      final states = <ContentState>[];
      controller.stateChanges.listen(states.add);

      expect(controller.state.status, equals(ContentStatus.loading));

      await controller.initialize();
      expect(controller.state.status, equals(ContentStatus.ready));
      expect(controller.isInitialized, isTrue);

      await controller.activate();
      expect(controller.isActive, isTrue);

      await controller.deactivate();
      expect(controller.isActive, isFalse);

      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(states.map((s) => s.status), contains(ContentStatus.ready));
    });

    test('should track unsaved changes', () async {
      await controller.initialize();
      expect(controller.hasUnsavedChanges, isFalse);

      controller.markAsModified();
      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.canSave, isTrue);

      await controller.save();
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.saveCount, equals(1));
    });

    test('should support undo/redo operations', () async {
      await controller.initialize();

      expect(controller.canUndo, isFalse);
      expect(controller.canRedo, isFalse);

      controller.performAction('action1');
      expect(controller.canUndo, isTrue);
      expect(controller.canRedo, isFalse);

      await controller.undo();
      expect(controller.canUndo, isFalse);
      expect(controller.canRedo, isTrue);

      await controller.redo();
      expect(controller.canUndo, isTrue);
      expect(controller.canRedo, isFalse);
    });

    test('should handle reload operation', () async {
      await controller.initialize();
      controller.markAsModified();

      expect(controller.hasUnsavedChanges, isTrue);

      await controller.reload();

      expect(controller.reloadCount, equals(1));
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.state.status, equals(ContentStatus.ready));
    });

    test('should emit content changes', () async {
      await controller.initialize();

      final contents = <String>[];
      controller.contentChanges.listen(contents.add);

      controller.updateContent('Content 1');
      controller.updateContent('Content 2');

      await Future.delayed(const Duration(milliseconds: 10));

      expect(contents, equals(['Content 1', 'Content 2']));
    });

    test('should handle errors gracefully', () async {
      await controller.initialize();

      controller.setError('Test error');

      expect(controller.state.status, equals(ContentStatus.error));
      expect(controller.state.errorMessage, equals('Test error'));
    });

    test('should validate save capability', () async {
      await controller.initialize();

      expect(controller.canSave, isFalse);

      controller.markAsModified();
      expect(controller.canSave, isTrue);

      controller.setError('Error');
      expect(controller.canSave, isFalse);
    });

    test('should dispose resources properly', () async {
      await controller.initialize();
      await controller.activate();

      expect(controller.isDisposed, isFalse);

      await controller.dispose();

      expect(controller.isDisposed, isTrue);
      expect(controller.isActive, isFalse);
    });

    test('should handle multiple state transitions', () async {
      final states = <ContentStatus>[];
      controller.stateChanges.listen((state) => states.add(state.status));

      await controller.initialize();
      controller.setStatus(ContentStatus.saving);
      await controller.save();
      controller.setStatus(ContentStatus.reloading);
      await controller.reload();

      await Future.delayed(const Duration(milliseconds: 10));

      expect(states, containsAll([
        ContentStatus.ready,
        ContentStatus.saving,
        ContentStatus.ready,
        ContentStatus.reloading,
        ContentStatus.ready,
      ]));
    });
  });

  group('ContentController State Management', () {
    late MockContentController controller;
    late TabModel tab;

    setUp(() {
      tab = TabModel(id: 'tab-1', title: 'Test', contentType: 'test');
      controller = MockContentController(tab);
    });

    tearDown(() {
      controller.dispose();
    });

    test('should maintain metadata in state', () async {
      await controller.initialize();

      controller.updateMetadata({
        'cursorPosition': 10,
        'scrollOffset': 100,
      });

      expect(controller.state.metadata['cursorPosition'], equals(10));
      expect(controller.state.metadata['scrollOffset'], equals(100));
    });

    test('should track action history', () {
      controller.performAction('action1');
      controller.performAction('action2');
      controller.performAction('action3');

      expect(controller.actionHistory, equals(['action1', 'action2', 'action3']));
      expect(controller.historyIndex, equals(2));
    });

    test('should limit undo history', () {
      // Perform more actions than the limit
      for (int i = 0; i < 150; i++) {
        controller.performAction('action$i');
      }

      expect(controller.actionHistory.length, lessThanOrEqualTo(100));
      expect(controller.canUndo, isTrue);
    });

    test('should clear redo stack on new action', () async {
      controller.performAction('action1');
      controller.performAction('action2');
      
      await controller.undo();
      expect(controller.canRedo, isTrue);

      controller.performAction('action3');
      expect(controller.canRedo, isFalse);
    });

    test('should preserve state during deactivation', () async {
      await controller.initialize();
      controller.updateContent('Test content');
      controller.markAsModified();

      await controller.deactivate();

      expect(controller.content, equals('Test content'));
      expect(controller.hasUnsavedChanges, isTrue);

      await controller.activate();

      expect(controller.content, equals('Test content'));
      expect(controller.hasUnsavedChanges, isTrue);
    });
  });
}