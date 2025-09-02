import 'event.dart';

/// Test event for unit testing
class TestEvent extends Event {
  final String data;
  final EventPriority priority;

  TestEvent({
    required this.data,
    this.priority = EventPriority.normal,
    super.id,
    super.timestamp,
    super.metadata,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TestEvent && other.data == data && other.priority == priority;
  }

  @override
  int get hashCode => Object.hash(data, priority);
}

/// Another test event for unit testing
class AnotherTestEvent extends Event {
  final int value;

  AnotherTestEvent({
    required this.value,
    super.id,
    super.timestamp,
    super.metadata,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AnotherTestEvent && other.value == value;
  }

  @override
  int get hashCode => value.hashCode;
}

/// Test event with priority for testing
class PriorityTestEvent extends Event {
  final EventPriority priority;
  final String message;

  PriorityTestEvent({
    required this.priority,
    required this.message,
    super.id,
    super.timestamp,
    super.metadata,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PriorityTestEvent &&
        other.priority == priority &&
        other.message == message;
  }

  @override
  int get hashCode => Object.hash(priority, message);
}