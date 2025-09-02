import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:viloterm/core/content/stateful_content_provider.dart';
import 'package:viloterm/core/content/models/content_state.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:viloterm/core/models/tab_model.dart';
import '../../../helpers/mocks/mock_content_providers.dart';

void main() {
  group('StatefulContentProvider', () {
    late MockStatefulContentProvider provider;

    setUp(() {
      provider = MockStatefulContentProvider(
        providerId: 'stateful-provider',
        displayName: 'Stateful Provider',
        icon: Icons.memory,
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('should create and manage controllers per tab', () {
      final tab1 = TabModel(id: 'tab-1', title: 'Tab 1', contentType: 'test');
      final tab2 = TabModel(id: 'tab-2', title: 'Tab 2', contentType: 'test');

      final controller1 = provider.getOrCreateController(tab1);
      final controller2 = provider.getOrCreateController(tab2);

      expect(controller1, isNot(equals(controller2)));
      expect(provider.getController('tab-1'), equals(controller1));
      expect(provider.getController('tab-2'), equals(controller2));
      expect(provider.controllerCount, equals(2));
    });

    test('should reuse existing controller for same tab', () {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');

      final controller1 = provider.getOrCreateController(tab);
      final controller2 = provider.getOrCreateController(tab);

      expect(controller1, same(controller2));
      expect(provider.controllerCount, equals(1));
    });

    test('should dispose controllers when tabs close', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      expect(controller.isDisposed, isFalse);

      await provider.disposeController('tab-1');

      expect(controller.isDisposed, isTrue);
      expect(provider.getController('tab-1'), isNull);
      expect(provider.controllerCount, equals(0));
    });

    test('should handle save through controller', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      controller.markAsModified();
      expect(controller.hasUnsavedChanges, isTrue);

      await provider.saveContent(tab);

      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.saveCount, equals(1));
    });

    test('should handle reload through controller', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      controller.markAsModified();

      await provider.reloadContent(tab);

      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.reloadCount, equals(1));
    });

    test('should build content with controller', () {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final context = MockBuildContext();

      final widget = provider.buildContent(context, tab);

      expect(widget, isA<Widget>());
      expect(provider.getController('tab-1'), isNotNull);
    });

    test('should handle multiple tabs independently', () async {
      final tab1 = TabModel(id: 'tab-1', title: 'Tab 1', contentType: 'test');
      final tab2 = TabModel(id: 'tab-2', title: 'Tab 2', contentType: 'test');
      final tab3 = TabModel(id: 'tab-3', title: 'Tab 3', contentType: 'test');

      final controller1 = provider.getOrCreateController(tab1);
      final controller2 = provider.getOrCreateController(tab2);
      final controller3 = provider.getOrCreateController(tab3);

      await controller1.initialize();
      await controller2.initialize();
      await controller3.initialize();

      controller1.markAsModified();
      controller2.updateContent('Tab 2 content');

      expect(controller1.hasUnsavedChanges, isTrue);
      expect(controller2.content, equals('Tab 2 content'));
      expect(controller3.hasUnsavedChanges, isFalse);

      await provider.saveContent(tab1);

      expect(controller1.hasUnsavedChanges, isFalse);
      expect(controller2.hasUnsavedChanges, isFalse);
      expect(controller1.saveCount, equals(1));
      expect(controller2.saveCount, equals(0));
    });

    test('should serialize state with controller data', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      controller.updateContent('Test content');
      controller.updateMetadata({'position': 42});

      final state = await provider.serializeState(tab);

      expect(state['content'], equals('Test content'));
      expect(state['metadata']['position'], equals(42));
      expect(state['hasUnsavedChanges'], isFalse);
    });

    test('should restore state to controller', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      
      final state = {
        'content': 'Restored content',
        'metadata': {'position': 100},
        'hasUnsavedChanges': true,
      };

      await provider.restoreState(tab, state);

      final controller = provider.getController('tab-1');
      expect(controller, isNotNull);
      expect(controller!.content, equals('Restored content'));
      expect(controller.state.metadata['position'], equals(100));
      expect(controller.hasUnsavedChanges, isTrue);
    });

    test('should handle controller initialization errors', () async {
      final tab = TabModel(id: 'tab-error', title: 'Error Tab', contentType: 'test');
      
      provider.failOnInitialize = true;
      final controller = provider.getOrCreateController(tab);

      await expectLater(
        controller.initialize(),
        throwsA(isA<Exception>()),
      );

      expect(controller.state.status, equals(ContentStatus.error));
    });

    test('should clean up all controllers on provider dispose', () async {
      final tabs = List.generate(5, (i) => 
        TabModel(id: 'tab-$i', title: 'Tab $i', contentType: 'test')
      );

      final controllers = tabs.map((tab) => 
        provider.getOrCreateController(tab)
      ).toList();

      for (final controller in controllers) {
        await controller.initialize();
      }

      expect(provider.controllerCount, equals(5));

      await provider.dispose();

      expect(provider.controllerCount, equals(0));
      for (final controller in controllers) {
        expect(controller.isDisposed, isTrue);
      }
    });

    test('should handle search through controller', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      controller.updateContent('Hello World\nTest Line\nHello Again');

      final results = await provider.search(
        tab,
        'Hello',
        const SearchOptions(),
      );

      expect(results, hasLength(2));
      expect(results[0].line, equals(1));
      expect(results[1].line, equals(3));
    });

    test('should handle replace through controller', () async {
      final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
      final controller = provider.getOrCreateController(tab);

      await controller.initialize();
      controller.updateContent('Hello World');

      await provider.replace(
        tab,
        'Hello',
        'Hi',
        const ReplaceOptions(all: false),
      );

      expect(controller.content, equals('Hi World'));
      expect(controller.hasUnsavedChanges, isTrue);
    });
  });

  group('StatefulContentProvider Performance', () {
    late MockStatefulContentProvider provider;

    setUp(() {
      provider = MockStatefulContentProvider(
        providerId: 'perf-provider',
        displayName: 'Performance Provider',
        icon: Icons.speed,
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('should handle many tabs efficiently', () async {
      final stopwatch = Stopwatch()..start();
      
      final tabs = List.generate(50, (i) => 
        TabModel(id: 'tab-$i', title: 'Tab $i', contentType: 'test')
      );

      for (final tab in tabs) {
        final controller = provider.getOrCreateController(tab);
        await controller.initialize();
      }

      stopwatch.stop();

      expect(provider.controllerCount, equals(50));
      expect(stopwatch.elapsedMilliseconds, lessThan(1000)); // Should be fast
    });

    test('should dispose many controllers efficiently', () async {
      final tabs = List.generate(50, (i) => 
        TabModel(id: 'tab-$i', title: 'Tab $i', contentType: 'test')
      );

      for (final tab in tabs) {
        final controller = provider.getOrCreateController(tab);
        await controller.initialize();
      }

      final stopwatch = Stopwatch()..start();
      await provider.dispose();
      stopwatch.stop();

      expect(provider.controllerCount, equals(0));
      expect(stopwatch.elapsedMilliseconds, lessThan(500)); // Disposal should be fast
    });
  });
}