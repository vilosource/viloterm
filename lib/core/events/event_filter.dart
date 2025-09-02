import 'event.dart';

/// Function type for event filtering
typedef EventFilter<T extends Event> = bool Function(T event);

/// Collection of common event filters
class EventFilters {
  /// Filter events by type
  static EventFilter<T> byType<T extends Event>(Type eventType) {
    return (event) => event.runtimeType == eventType;
  }

  /// Filter events by metadata key
  static EventFilter<T> byMetadata<T extends Event>(
    String key,
    dynamic value,
  ) {
    return (event) => event.metadata[key] == value;
  }

  /// Filter events by time range
  static EventFilter<T> byTimeRange<T extends Event>(
    DateTime start,
    DateTime end,
  ) {
    return (event) =>
        event.timestamp.isAfter(start) && event.timestamp.isBefore(end);
  }

  /// Combine multiple filters with AND logic
  static EventFilter<T> and<T extends Event>(
    List<EventFilter<T>> filters,
  ) {
    return (event) => filters.every((filter) => filter(event));
  }

  /// Combine multiple filters with OR logic
  static EventFilter<T> or<T extends Event>(
    List<EventFilter<T>> filters,
  ) {
    return (event) => filters.any((filter) => filter(event));
  }

  /// Combine filters with AND logic (alias for and)
  static EventFilter<T> combine<T extends Event>(
    List<EventFilter<T>> filters,
  ) {
    return and(filters);
  }
}