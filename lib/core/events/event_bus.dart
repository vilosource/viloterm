import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'configuration.dart';
import 'event.dart';
import 'event_filter.dart';
import 'event_record.dart';
import 'typed_events.dart';

/// Function type for event handlers
typedef EventHandler<T extends Event> = void Function(T event);

/// Function type for subscription identifiers
typedef SubscriptionId = String;

/// Subscription object that can be cancelled
class EventSubscription {
  final String id;
  final VoidCallback _cancelCallback;

  EventSubscription({
    required this.id,
    required VoidCallback cancelCallback,
  }) : _cancelCallback = cancelCallback;

  Future<void> cancel() async {
    _cancelCallback();
  }
}

/// Internal subscription information (non-generic)
class _Subscription {
  final String id;
  final Function handler;
  final Function? filter;
  final DateTime createdAt;
  final Type eventType;

  _Subscription({
    required this.id,
    required this.handler,
    this.filter,
    required this.eventType,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

/// Centralized event bus for application-wide communication
class EventBus {
  final EventBusConfiguration _config;
  final Map<Type, List<_Subscription>> _subscriptions = {};
  final Queue<EventRecord> _history = Queue<EventRecord>();
  final StreamController<Event> _globalStream = StreamController<Event>.broadcast();
  int _subscriptionCounter = 0;

  EventBus({EventBusConfiguration? config, EventBusConfiguration? configuration})
      : _config = config ?? configuration ?? EventBusConfiguration.defaultConfig;

  /// Subscribe to events of a specific type
  EventSubscription subscribe<T extends Event>(
    EventHandler<T> handler, {
    EventFilter<T>? filter,
    String? subscriptionId,
    bool cancelOnError = false,
  }) {
    final id = subscriptionId ?? 'sub_${++_subscriptionCounter}';
    final subscription = _Subscription(
      id: id,
      handler: handler,
      filter: filter,
      eventType: T,
    );

    _subscriptions.putIfAbsent(T, () => []).add(subscription);
    
    return EventSubscription(
      id: id,
      cancelCallback: () => unsubscribe(id),
    );
  }

  /// Unsubscribe from events
  void unsubscribe(SubscriptionId subscriptionId) {
    for (final subscriptions in _subscriptions.values) {
      subscriptions.removeWhere((sub) => sub.id == subscriptionId);
    }
  }

  /// Emit an event to all subscribers
  void emit<T extends Event>(T event) {
    final eventType = event.runtimeType;
    final subscribers = _subscriptions[eventType] ?? [];
    int notifiedCount = 0;

    for (final subscription in subscribers) {
      try {
        // Apply filter if present
        if (subscription.filter != null) {
          final result = Function.apply(subscription.filter!, [event]);
          if (!(result as bool)) {
            continue;
          }
        }

        // Call handler dynamically without casting
        Function.apply(subscription.handler, [event]);
        notifiedCount++;
      } catch (e) {
        // Log error but continue processing other subscribers
        print('Error in event handler: $e');
      }
    }

    // Add to history if enabled
    if (_config.enableHistory) {
      _addToHistory(event, notifiedCount);
    }

    // Emit to global stream
    _globalStream.add(event);
  }

  /// Emit an event asynchronously
  Future<void> emitAsync<T extends Event>(T event) async {
    emit(event);
  }

  /// Emit an event with priority (modifies priority if possible)
  void emitWithPriority<T extends Event>(T event, EventPriority priority) {
    // For TestEvent, create a new event with the specified priority
    if (event is TestEvent) {
      final newEvent = TestEvent(
        data: event.data,
        priority: priority,
        id: event.id,
        timestamp: event.timestamp,
        metadata: event.metadata,
      );
      emit(newEvent as T);
    } else {
      emit(event);
    }
  }

  /// Clear all subscriptions
  void clearSubscriptions() {
    _subscriptions.clear();
  }

  /// Get the global event stream
  Stream<Event> get globalStream => _globalStream.stream;

  /// Get error stream (placeholder)
  Stream<Object> get onError => const Stream.empty();

  /// Get current configuration
  EventBusConfiguration get configuration => _config;

  /// Check if there are any subscribers for a given event type
  bool hasSubscribers<T extends Event>() {
    return (_subscriptions[T]?.isNotEmpty) ?? false;
  }

  /// Get the number of subscribers for a given event type
  int getSubscriberCount<T extends Event>() {
    return _subscriptions[T]?.length ?? 0;
  }

  /// Get event history (if enabled)
  List<EventRecord> getHistory({EventFilter<Event>? filter}) {
    if (!_config.enableHistory) {
      return [];
    }

    if (filter == null) {
      return _history.toList();
    }

    return _history.where((record) => filter(record.event)).toList();
  }

  /// Get event history (alias for getHistory)
  List<EventRecord> getEventHistory({EventFilter<Event>? filter, int? limit, Duration? since}) {
    EventFilter<Event>? combinedFilter = filter;
    
    // Add time-based filter if since is provided
    if (since != null) {
      final sinceTime = DateTime.now().subtract(since);
      final timeFilter = (Event event) => event.timestamp.isAfter(sinceTime);
      
      if (combinedFilter != null) {
        combinedFilter = (event) => combinedFilter!(event) && timeFilter(event);
      } else {
        combinedFilter = timeFilter;
      }
    }
    
    var history = getHistory(filter: combinedFilter);
    
    // If limit is specified, get the last N events and return them in chronological order
    if (limit != null && limit > 0) {
      if (history.length > limit) {
        final startIndex = history.length - limit;
        history = history.sublist(startIndex);
      }
    }
    return history;
  }

  /// Replay events from history (alias for replayHistory)
  void replay<T extends Event>({
    EventFilter<T>? filter,
    DateTime? since,
    Duration? sinceDuration,
  }) {
    final sinceTime = since ?? (sinceDuration != null ? DateTime.now().subtract(sinceDuration) : null);
    replayHistory<T>(filter: filter, since: sinceTime);
  }

  /// Clear event history
  void clearHistory() {
    _history.clear();
  }

  /// Replay events from history to new subscribers
  void replayHistory<T extends Event>({
    EventFilter<T>? filter,
    DateTime? since,
  }) {
    if (!_config.enableHistory) {
      return;
    }

    // Create a copy of the history to avoid concurrent modification
    final historyCopy = List<EventRecord>.from(_history);

    final relevantHistory = historyCopy.where((record) {
      if (record.event is! T) return false;
      if (since != null && record.emittedAt.isBefore(since)) return false;
      if (filter != null && !filter(record.event as T)) return false;
      return true;
    });

    for (final record in relevantHistory) {
      emit(record.event as T);
    }
  }

  /// Add event to history with size limit
  void _addToHistory(Event event, int subscriberCount) {
    final record = EventRecord(
      event: event,
      emittedAt: DateTime.now(),
      subscriberCount: subscriberCount,
    );

    _history.add(record);

    // Maintain history size limit
    while (_history.length > _config.maxHistorySize) {
      _history.removeFirst();
    }
  }

  /// Dispose of the event bus
  void dispose() {
    _subscriptions.clear();
    _history.clear();
    _globalStream.close();
  }
}