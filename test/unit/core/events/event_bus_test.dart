import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/events/event_bus.dart';
import 'package:viloterm/core/events/event.dart';
import 'package:viloterm/core/events/typed_events.dart';
import 'package:viloterm/core/events/configuration.dart';
import 'package:viloterm/core/events/event_record.dart';
import 'package:viloterm/core/events/event_filter.dart';

// Test event class
class TestEvent extends Event {
  final String data;
  
  TestEvent({
    required this.data,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}

// Another test event for type safety testing
class AnotherTestEvent extends Event {
  final int value;
  
  AnotherTestEvent({
    required this.value,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}

void main() {
  group('EventBus Core Functionality', () {
    late EventBus eventBus;
    
    setUp(() {
      eventBus = EventBus();
    });
    
    tearDown(() {
      eventBus.dispose();
    });
    
    test('should emit and receive typed events', () async {
      final receivedEvents = <TestEvent>[];
      
      eventBus.subscribe<TestEvent>((event) {
        receivedEvents.add(event);
      });
      
      final event = TestEvent(data: 'test-data');
      eventBus.emit(event);
      
      await Future.microtask(() {});
      
      expect(receivedEvents, hasLength(1));
      expect(receivedEvents.first.data, equals('test-data'));
      expect(receivedEvents.first.id, equals(event.id));
    });
    
    test('should support multiple subscribers for same event type', () async {
      var subscriber1Count = 0;
      var subscriber2Count = 0;
      
      eventBus.subscribe<TestEvent>((_) => subscriber1Count++);
      eventBus.subscribe<TestEvent>((_) => subscriber2Count++);
      
      eventBus.emit(TestEvent(data: 'test'));
      await Future.microtask(() {});
      
      expect(subscriber1Count, equals(1));
      expect(subscriber2Count, equals(1));
    });
    
    test('should not mix different event types', () async {
      final testEvents = <TestEvent>[];
      final anotherEvents = <AnotherTestEvent>[];
      
      eventBus.subscribe<TestEvent>((event) => testEvents.add(event));
      eventBus.subscribe<AnotherTestEvent>((event) => anotherEvents.add(event));
      
      eventBus.emit(TestEvent(data: 'test'));
      eventBus.emit(AnotherTestEvent(value: 42));
      
      await Future.microtask(() {});
      
      expect(testEvents, hasLength(1));
      expect(anotherEvents, hasLength(1));
      expect(testEvents.first.data, equals('test'));
      expect(anotherEvents.first.value, equals(42));
    });
    
    test('should emit events asynchronously', () async {
      final events = <TestEvent>[];
      
      eventBus.subscribe<TestEvent>((event) => events.add(event));
      
      await eventBus.emitAsync(TestEvent(data: 'async'));
      
      expect(events, hasLength(1));
      expect(events.first.data, equals('async'));
    });
    
    test('should support event priority', () async {
      final events = <TestEvent>[];
      
      eventBus.subscribe<TestEvent>((event) => events.add(event));
      
      final normalEvent = TestEvent(data: 'normal');
      final highEvent = TestEvent(data: 'high');
      
      eventBus.emit(normalEvent);
      eventBus.emitWithPriority(highEvent, EventPriority.high);
      
      await Future.microtask(() {});
      
      expect(events, hasLength(2));
      expect(normalEvent.priority, equals(EventPriority.normal));
      expect(highEvent.priority, equals(EventPriority.high));
    });
    
    test('should filter events based on criteria', () async {
      final highPriorityEvents = <TestEvent>[];
      
      eventBus.subscribe<TestEvent>(
        (event) => highPriorityEvents.add(event),
        filter: (event) => event.metadata['priority'] == 'high',
      );
      
      eventBus.emit(TestEvent(
        data: 'high-priority',
        metadata: {'priority': 'high'},
      ));
      
      eventBus.emit(TestEvent(
        data: 'low-priority',
        metadata: {'priority': 'low'},
      ));
      
      await Future.microtask(() {});
      
      expect(highPriorityEvents, hasLength(1));
      expect(highPriorityEvents.first.data, equals('high-priority'));
    });
    
    test('should generate unique event IDs', () {
      final event1 = TestEvent(data: 'event1');
      final event2 = TestEvent(data: 'event2');
      
      expect(event1.id, isNot(equals(event2.id)));
      expect(event1.id, startsWith('evt_'));
      expect(event2.id, startsWith('evt_'));
    });
    
    test('should include timestamp in events', () {
      final before = DateTime.now();
      final event = TestEvent(data: 'timed');
      final after = DateTime.now();
      
      expect(event.timestamp.isAfter(before) || 
             event.timestamp.isAtSameMomentAs(before), isTrue);
      expect(event.timestamp.isBefore(after) || 
             event.timestamp.isAtSameMomentAs(after), isTrue);
    });
  });
  
  group('EventBus Subscription Management', () {
    late EventBus eventBus;
    
    setUp(() {
      eventBus = EventBus();
    });
    
    tearDown(() {
      eventBus.dispose();
    });
    
    test('should unsubscribe by subscription ID', () async {
      var eventCount = 0;
      
      eventBus.subscribe<TestEvent>(
        (_) => eventCount++,
        subscriptionId: 'test-sub',
      );
      
      eventBus.emit(TestEvent(data: 'first'));
      await Future.microtask(() {});
      expect(eventCount, equals(1));
      
      eventBus.unsubscribe('test-sub');
      
      eventBus.emit(TestEvent(data: 'second'));
      await Future.microtask(() {});
      expect(eventCount, equals(1)); // Should not increase
    });
    
    test('should cancel subscription via StreamSubscription', () async {
      var eventCount = 0;
      
      final subscription = eventBus.subscribe<TestEvent>(
        (_) => eventCount++,
      );
      
      eventBus.emit(TestEvent(data: 'first'));
      await Future.microtask(() {});
      expect(eventCount, equals(1));
      
      await subscription.cancel();
      
      eventBus.emit(TestEvent(data: 'second'));
      await Future.microtask(() {});
      expect(eventCount, equals(1)); // Should not increase
    });
    
    test('should handle subscription errors gracefully', () async {
      final errors = <Object>[];
      var successCount = 0;
      
      eventBus.subscribe<TestEvent>(
        (event) {
          if (event.data == 'error') {
            throw Exception('Test error');
          }
          successCount++;
        },
        subscriptionId: 'error-sub',
        cancelOnError: false,
      );
      
      eventBus.onError.listen(errors.add);
      
      eventBus.emit(TestEvent(data: 'error'));
      eventBus.emit(TestEvent(data: 'success'));
      
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(errors, hasLength(1));
      expect(errors.first.toString(), contains('Test error'));
      expect(successCount, equals(1));
    });
    
    test('should cancel subscription on error when specified', () async {
      var eventCount = 0;
      
      eventBus.subscribe<TestEvent>(
        (event) {
          eventCount++;
          if (event.data == 'error') {
            throw Exception('Cancel me');
          }
        },
        cancelOnError: true,
      );
      
      eventBus.emit(TestEvent(data: 'first'));
      await Future.microtask(() {});
      expect(eventCount, equals(1));
      
      eventBus.emit(TestEvent(data: 'error'));
      await Future.microtask(() {});
      expect(eventCount, equals(2));
      
      eventBus.emit(TestEvent(data: 'third'));
      await Future.microtask(() {});
      expect(eventCount, equals(2)); // Should not increase after error
    });
    
    test('should dispose all subscriptions on dispose', () async {
      var count1 = 0;
      var count2 = 0;
      
      eventBus.subscribe<TestEvent>((_) => count1++, subscriptionId: 'sub1');
      eventBus.subscribe<TestEvent>((_) => count2++, subscriptionId: 'sub2');
      
      eventBus.emit(TestEvent(data: 'before'));
      await Future.microtask(() {});
      expect(count1, equals(1));
      expect(count2, equals(1));
      
      eventBus.dispose();
      
      // Create new event bus to test old subscriptions are gone
      eventBus = EventBus();
      eventBus.emit(TestEvent(data: 'after'));
      await Future.microtask(() {});
      expect(count1, equals(1)); // Should not increase
      expect(count2, equals(1)); // Should not increase
    });
  });
  
  group('EventBus History and Replay', () {
    late EventBus eventBus;
    
    setUp(() {
      eventBus = EventBus(
        configuration: const EventBusConfiguration(
          enableHistory: true,
          maxHistorySize: 10,
        ),
      );
    });
    
    tearDown(() {
      eventBus.dispose();
    });
    
    test('should maintain event history', () {
      for (int i = 0; i < 5; i++) {
        eventBus.emit(TestEvent(data: 'event-$i'));
      }
      
      final history = eventBus.getEventHistory();
      
      expect(history, hasLength(5));
      expect(history.first.event, isA<TestEvent>());
      expect((history.first.event as TestEvent).data, equals('event-0'));
    });
    
    test('should replay historical events', () async {
      final replayedEvents = <TestEvent>[];
      
      // Emit events before subscription
      for (int i = 0; i < 3; i++) {
        eventBus.emit(TestEvent(data: 'original-$i'));
      }
      
      // Subscribe after events were emitted
      eventBus.subscribe<TestEvent>((event) {
        replayedEvents.add(event);
      });
      
      // Replay events
      eventBus.replay<TestEvent>();
      
      await Future.microtask(() {});
      
      expect(replayedEvents, hasLength(3));
      expect(replayedEvents.map((e) => e.data), 
             equals(['original-0', 'original-1', 'original-2']));
    });
    
    test('should limit history size', () {
      for (int i = 0; i < 15; i++) {
        eventBus.emit(TestEvent(data: 'event-$i'));
      }
      
      final history = eventBus.getEventHistory();
      
      expect(history, hasLength(10)); // Max history size
      expect((history.first.event as TestEvent).data, equals('event-5'));
      expect((history.last.event as TestEvent).data, equals('event-14'));
    });
    
    test('should filter replayed events', () async {
      final replayedEvents = <TestEvent>[];
      
      // Emit various events
      eventBus.emit(TestEvent(data: 'keep', metadata: {'replay': true}));
      eventBus.emit(TestEvent(data: 'skip', metadata: {'replay': false}));
      eventBus.emit(TestEvent(data: 'keep2', metadata: {'replay': true}));
      
      // Subscribe
      eventBus.subscribe<TestEvent>((event) {
        replayedEvents.add(event);
      });
      
      // Replay with filter
      eventBus.replay<TestEvent>(
        filter: (event) => event.metadata['replay'] == true,
      );
      
      await Future.microtask(() {});
      
      expect(replayedEvents, hasLength(2));
      expect(replayedEvents.map((e) => e.data), equals(['keep', 'keep2']));
    });
    
    test('should get history with time limit', () async {
      // Emit events with delays
      eventBus.emit(TestEvent(data: 'old'));
      await Future.delayed(const Duration(milliseconds: 50));
      eventBus.emit(TestEvent(data: 'recent1'));
      eventBus.emit(TestEvent(data: 'recent2'));
      
      final history = eventBus.getEventHistory(
        since: const Duration(milliseconds: 40),
      );
      
      expect(history.length, lessThanOrEqualTo(2));
      expect(history.any((r) => (r.event as TestEvent).data == 'old'), isFalse);
    });
    
    test('should get limited history', () {
      for (int i = 0; i < 10; i++) {
        eventBus.emit(TestEvent(data: 'event-$i'));
      }
      
      final history = eventBus.getEventHistory(limit: 3);
      
      expect(history, hasLength(3));
      expect((history.first.event as TestEvent).data, equals('event-7'));
      expect((history.last.event as TestEvent).data, equals('event-9'));
    });
  });
  
  group('EventBus System Events', () {
    late EventBus eventBus;
    
    setUp(() {
      eventBus = EventBus();
    });
    
    tearDown(() {
      eventBus.dispose();
    });
    
    test('should handle system events', () async {
      final systemEvents = <SystemEvent>[];
      
      eventBus.subscribe<SystemEvent>((event) {
        systemEvents.add(event);
      });
      
      eventBus.emit(SystemEvent(
        type: SystemEventType.applicationStarted,
        data: {'version': '1.0.0'},
      ));
      
      eventBus.emit(SystemEvent(
        type: SystemEventType.pluginLoaded,
        data: {'pluginId': 'test-plugin'},
      ));
      
      await Future.microtask(() {});
      
      expect(systemEvents, hasLength(2));
      expect(systemEvents[0].type, equals(SystemEventType.applicationStarted));
      expect(systemEvents[0].data['version'], equals('1.0.0'));
      expect(systemEvents[1].type, equals(SystemEventType.pluginLoaded));
      expect(systemEvents[1].data['pluginId'], equals('test-plugin'));
    });
    
    test('should handle user action events', () async {
      final userActions = <UserActionEvent>[];
      
      eventBus.subscribe<UserActionEvent>((event) {
        userActions.add(event);
      });
      
      eventBus.emit(UserActionEvent(
        action: 'click',
        parameters: {'button': 'submit'},
        source: 'main-form',
      ));
      
      await Future.microtask(() {});
      
      expect(userActions, hasLength(1));
      expect(userActions.first.action, equals('click'));
      expect(userActions.first.parameters['button'], equals('submit'));
      expect(userActions.first.source, equals('main-form'));
    });
    
    test('should handle error events', () async {
      final errorEvents = <ErrorEvent>[];
      
      eventBus.subscribe<ErrorEvent>((event) {
        errorEvents.add(event);
      });
      
      eventBus.emit(ErrorEvent(
        error: Exception('Test error'),
        context: 'test-context',
        severity: ErrorSeverity.warning,
      ));
      
      await Future.microtask(() {});
      
      expect(errorEvents, hasLength(1));
      expect(errorEvents.first.error, isA<Exception>());
      expect(errorEvents.first.context, equals('test-context'));
      expect(errorEvents.first.severity, equals(ErrorSeverity.warning));
    });
  });
  
  group('EventBus Filters', () {
    test('should filter by metadata', () {
      final filter = EventFilters.byMetadata<TestEvent>('type', 'important');
      
      final importantEvent = TestEvent(
        data: 'important',
        metadata: {'type': 'important'},
      );
      
      final normalEvent = TestEvent(
        data: 'normal',
        metadata: {'type': 'normal'},
      );
      
      expect(filter(importantEvent), isTrue);
      expect(filter(normalEvent), isFalse);
    });
    
    test('should filter by time range', () {
      final now = DateTime.now();
      final start = now.subtract(const Duration(hours: 1));
      final end = now.add(const Duration(hours: 1));
      
      final filter = EventFilters.byTimeRange<TestEvent>(start, end);
      
      final currentEvent = TestEvent(data: 'current');
      expect(filter(currentEvent), isTrue);
    });
    
    test('should combine multiple filters', () {
      final filter1 = EventFilters.byMetadata<TestEvent>('type', 'important');
      final filter2 = EventFilters.byMetadata<TestEvent>('status', 'active');
      
      final combined = EventFilters.combine<TestEvent>([filter1, filter2]);
      
      final matchingEvent = TestEvent(
        data: 'match',
        metadata: {'type': 'important', 'status': 'active'},
      );
      
      final partialEvent = TestEvent(
        data: 'partial',
        metadata: {'type': 'important', 'status': 'inactive'},
      );
      
      expect(combined(matchingEvent), isTrue);
      expect(combined(partialEvent), isFalse);
    });
  });
  
  group('EventBus Configuration', () {
    test('should respect configuration settings', () {
      const config = EventBusConfiguration(
        enableLogging: true,
        enableHistory: false,
        maxHistorySize: 5,
        enableDeadLetterQueue: true,
        eventTimeout: Duration(seconds: 10),
        propagateErrors: true,
      );
      
      final eventBus = EventBus(configuration: config);
      
      // Emit events
      for (int i = 0; i < 10; i++) {
        eventBus.emit(TestEvent(data: 'event-$i'));
      }
      
      // History should be empty when disabled
      if (!config.enableHistory) {
        expect(eventBus.getEventHistory(), isEmpty);
      }
      
      eventBus.dispose();
    });
    
    test('should use default configuration', () {
      const defaultConfig = EventBusConfiguration();
      
      expect(defaultConfig.enableLogging, isFalse);
      expect(defaultConfig.enableHistory, isTrue);
      expect(defaultConfig.maxHistorySize, equals(1000));
      expect(defaultConfig.enableDeadLetterQueue, isTrue);
      expect(defaultConfig.eventTimeout, equals(const Duration(seconds: 5)));
      expect(defaultConfig.propagateErrors, isFalse);
    });
  });
}