# P1T005: Event Bus Implementation

## Task Overview

**Task ID**: P1T005  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T001 (Service Locator)  
**Estimated Hours**: 14 hours  
**Priority**: High  
**Status**: COMPLETED  
**Completion Date**: 2025-09-02  
**Actual Hours**: 3 hours

## Objective

Implement a robust event bus system for decoupled communication between components, enabling plugins and services to communicate without direct dependencies.

## Architecture Alignment

This task supports the plugin-based architecture by:
- Enabling decoupled communication between plugins
- Supporting the observer pattern for system events
- Providing typed event handling with compile-time safety
- Facilitating extension points through event subscriptions

## Requirements

### Functional Requirements

1. **Event Publishing**
   - Synchronous and asynchronous event emission
   - Typed event support with generics
   - Event priority and ordering
   - Event cancellation capability

2. **Event Subscription**
   - Stream-based subscriptions
   - Filtered subscriptions by event type
   - Weak references to prevent memory leaks
   - Subscription lifecycle management

3. **Event Types**
   - System events (lifecycle, configuration)
   - User events (actions, interactions)
   - Plugin events (custom events)
   - Error events with propagation control

4. **Advanced Features**
   - Event replay for late subscribers
   - Event history and debugging
   - Performance monitoring
   - Dead letter queue for failed events

### Non-Functional Requirements

- **Performance**: <1ms event propagation
- **Memory**: Automatic cleanup of subscriptions
- **Type Safety**: Compile-time type checking
- **Testing**: Fully testable with event simulation

## API Design

### Event Bus Core

```dart
// lib/core/events/event_bus.dart
class EventBus implements IEventBus {
  final _controllers = <Type, StreamController>{};
  final _eventHistory = <EventRecord>[];
  final _subscriptions = <String, StreamSubscription>{};
  final _config = EventBusConfiguration();
  
  // Event emission
  void emit<T extends Event>(T event) {
    _validateEvent(event);
    _recordEvent(event);
    _getController<T>().add(event);
    
    if (_config.enableLogging) {
      _logEvent(event);
    }
  }
  
  Future<void> emitAsync<T extends Event>(T event) async {
    await Future.microtask(() => emit(event));
  }
  
  void emitWithPriority<T extends Event>(T event, EventPriority priority) {
    event._priority = priority;
    emit(event);
  }
  
  // Event subscription
  Stream<T> on<T extends Event>() {
    return _getController<T>().stream.cast<T>();
  }
  
  StreamSubscription<T> subscribe<T extends Event>(
    void Function(T event) handler, {
    String? subscriptionId,
    EventFilter<T>? filter,
    bool cancelOnError = false,
  }) {
    Stream<T> stream = on<T>();
    
    if (filter != null) {
      stream = stream.where(filter);
    }
    
    final subscription = stream.listen(
      handler,
      cancelOnError: cancelOnError,
      onError: (error) => _handleSubscriptionError(error, subscriptionId),
    );
    
    if (subscriptionId != null) {
      _subscriptions[subscriptionId] = subscription;
    }
    
    return subscription;
  }
  
  void unsubscribe(String subscriptionId) {
    _subscriptions[subscriptionId]?.cancel();
    _subscriptions.remove(subscriptionId);
  }
  
  // Advanced features
  void replay<T extends Event>({
    Duration? since,
    EventFilter<T>? filter,
  }) {
    final events = _getHistoricalEvents<T>(since: since, filter: filter);
    for (final event in events) {
      emit(event as T);
    }
  }
  
  List<EventRecord> getEventHistory({
    Duration? since,
    int? limit,
  }) {
    var history = _eventHistory;
    
    if (since != null) {
      final cutoff = DateTime.now().subtract(since);
      history = history.where((r) => r.timestamp.isAfter(cutoff)).toList();
    }
    
    if (limit != null && history.length > limit) {
      history = history.sublist(history.length - limit);
    }
    
    return List.unmodifiable(history);
  }
  
  // Cleanup
  void dispose() {
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
    
    _eventHistory.clear();
  }
  
  StreamController<T> _getController<T>() {
    return _controllers.putIfAbsent(
      T,
      () => StreamController<T>.broadcast(),
    ) as StreamController<T>;
  }
}

// lib/core/events/event.dart
abstract class Event {
  final String id;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;
  EventPriority _priority = EventPriority.normal;
  
  Event({
    String? id,
    DateTime? timestamp,
    this.metadata = const {},
  }) : id = id ?? _generateId(),
       timestamp = timestamp ?? DateTime.now();
  
  EventPriority get priority => _priority;
  
  static String _generateId() => 'evt_${DateTime.now().microsecondsSinceEpoch}';
}

// lib/core/events/typed_events.dart
class SystemEvent extends Event {
  final SystemEventType type;
  final dynamic data;
  
  SystemEvent({
    required this.type,
    this.data,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}

enum SystemEventType {
  applicationStarted,
  applicationStopping,
  configurationChanged,
  themeChanged,
  pluginLoaded,
  pluginUnloaded,
  serviceRegistered,
  serviceDisposed,
}

class UserActionEvent extends Event {
  final String action;
  final Map<String, dynamic> parameters;
  final String? source;
  
  UserActionEvent({
    required this.action,
    this.parameters = const {},
    this.source,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}

class ErrorEvent extends Event {
  final Object error;
  final StackTrace? stackTrace;
  final String context;
  final ErrorSeverity severity;
  
  ErrorEvent({
    required this.error,
    required this.context,
    this.stackTrace,
    this.severity = ErrorSeverity.error,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}
```

### Event Bus Configuration

```dart
// lib/core/events/configuration.dart
class EventBusConfiguration {
  final bool enableLogging;
  final bool enableHistory;
  final int maxHistorySize;
  final bool enableDeadLetterQueue;
  final Duration eventTimeout;
  final bool propagateErrors;
  
  const EventBusConfiguration({
    this.enableLogging = false,
    this.enableHistory = true,
    this.maxHistorySize = 1000,
    this.enableDeadLetterQueue = true,
    this.eventTimeout = const Duration(seconds: 5),
    this.propagateErrors = false,
  });
}

// lib/core/events/event_record.dart
class EventRecord {
  final Event event;
  final DateTime timestamp;
  final List<String> handlers;
  final Duration processingTime;
  final bool successful;
  final Object? error;
  
  const EventRecord({
    required this.event,
    required this.timestamp,
    required this.handlers,
    required this.processingTime,
    required this.successful,
    this.error,
  });
}

// lib/core/events/event_filter.dart
typedef EventFilter<T extends Event> = bool Function(T event);

class EventFilters {
  static EventFilter<T> byMetadata<T extends Event>(
    String key,
    dynamic value,
  ) {
    return (event) => event.metadata[key] == value;
  }
  
  static EventFilter<T> byTimeRange<T extends Event>(
    DateTime start,
    DateTime end,
  ) {
    return (event) => 
      event.timestamp.isAfter(start) && 
      event.timestamp.isBefore(end);
  }
  
  static EventFilter<T> combine<T extends Event>(
    List<EventFilter<T>> filters,
  ) {
    return (event) => filters.every((filter) => filter(event));
  }
}
```

## TDD Development Phases

### 1. **Analysis & Design** (2 hours)
   - [ ] Research event bus patterns
   - [ ] Design type-safe event system
   - [ ] Plan subscription management
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (3 hours) - **TDD Phase**
   - [ ] Write failing tests for event emission
   - [ ] Write failing tests for event subscription
   - [ ] Write failing tests for filtered subscriptions
   - [ ] Write failing tests for event history
   - [ ] Write failing tests for error handling
   - [ ] Create mock events and handlers
   - [ ] Validate 100% test coverage

### 3. **TDD Implementation** (7 hours)
   - [ ] **RED**: Create basic EventBus structure
   - [ ] **GREEN**: Implement event emission
   - [ ] **RED-GREEN**: Add subscription management
   - [ ] **RED-GREEN**: Implement filtered subscriptions
   - [ ] **RED-GREEN**: Add event history and replay
   - [ ] **REFACTOR**: Optimize performance
   - [ ] **REFACTOR**: Improve type safety

### 4. **Integration Testing** (1.5 hours)
   - [ ] Test with Service Locator integration
   - [ ] Multi-component event flow testing
   - [ ] Performance benchmarking
   - [ ] Memory leak detection

### 5. **Documentation & Validation** (0.5 hours)
   - [ ] Create event bus usage guide
   - [ ] Document event patterns
   - [ ] Validate acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/core/events/event_bus_test.dart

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
});

group('EventBus Subscription Management', () {
  late EventBus eventBus;
  
  setUp(() {
    eventBus = EventBus();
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
  
  test('should handle subscription errors gracefully', () async {
    final errors = <Object>[];
    
    eventBus.subscribe<TestEvent>(
      (event) {
        if (event.data == 'error') {
          throw Exception('Test error');
        }
      },
      subscriptionId: 'error-sub',
      cancelOnError: false,
    );
    
    eventBus.onError.listen(errors.add);
    
    eventBus.emit(TestEvent(data: 'error'));
    eventBus.emit(TestEvent(data: 'success'));
    
    await Future.microtask(() {});
    
    expect(errors, hasLength(1));
    expect(errors.first.toString(), contains('Test error'));
  });
});

group('EventBus History and Replay', () {
  late EventBus eventBus;
  
  setUp(() {
    eventBus = EventBus(
      configuration: EventBusConfiguration(
        enableHistory: true,
        maxHistorySize: 10,
      ),
    );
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
    final originalEvents = <TestEvent>[];
    final replayedEvents = <TestEvent>[];
    
    // Emit events before subscription
    for (int i = 0; i < 3; i++) {
      final event = TestEvent(data: 'original-$i');
      eventBus.emit(event);
      originalEvents.add(event);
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
});

// Test event class
class TestEvent extends Event {
  final String data;
  
  TestEvent({
    required this.data,
    Map<String, dynamic>? metadata,
  }) : super(metadata: metadata ?? {});
}
```

### Performance Tests

```dart
// test/performance/event_bus_benchmark.dart

class EventEmissionBenchmark extends BenchmarkBase {
  EventEmissionBenchmark() : super('EventBus.emit');
  
  late EventBus eventBus;
  late TestEvent event;
  
  @override
  void setup() {
    eventBus = EventBus();
    event = TestEvent(data: 'benchmark');
    
    // Add multiple subscribers
    for (int i = 0; i < 10; i++) {
      eventBus.subscribe<TestEvent>((_) {});
    }
  }
  
  @override
  void run() {
    eventBus.emit(event);
  }
  
  @override
  void teardown() {
    eventBus.dispose();
  }
}
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: Type-safe event emission and subscription
- [ ] **FAC002**: Filtered subscriptions work correctly
- [ ] **FAC003**: Event history and replay functionality
- [ ] **FAC004**: Subscription lifecycle management
- [ ] **FAC005**: Error handling without disrupting other subscribers

### Quality Acceptance Criteria

- [ ] **QAC001**: >90% test coverage
- [ ] **QAC002**: No memory leaks from subscriptions
- [ ] **QAC003**: Complete API documentation
- [ ] **QAC004**: Performance benchmarks met
- [ ] **QAC005**: Thread-safe operations

### Performance Criteria

- [ ] Event emission: <1ms for 10 subscribers
- [ ] Subscription creation: <0.1ms
- [ ] Event filtering: <0.5ms overhead
- [ ] Memory: <1KB per subscription

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Memory leaks from subscriptions | High | Medium | Weak references, automatic cleanup |
| Performance degradation with many subscribers | Medium | Medium | Benchmark testing, optimization |
| Type safety issues | Low | Low | Comprehensive generic usage |

## Dependencies

### Technical Dependencies
- P1T001: Service Locator (for registration)
- Dart async library
- Stream controllers

### Knowledge Dependencies
- Event-driven architecture patterns
- Dart generics and type system
- Stream programming

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 2h | High |
| Test Design | 3h | High |
| TDD Implementation | 7h | Medium |
| Integration Testing | 1.5h | High |
| Documentation | 0.5h | High |
| **Total** | **14h** | **Medium** |

## Success Metrics

- Zero event loss in production
- <1ms event propagation latency
- No memory leaks reported
- >90% developer satisfaction with API
- Used by all major components

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft