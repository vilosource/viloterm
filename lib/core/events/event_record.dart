import 'event.dart';

/// Record of an event emission for history tracking
class EventRecord {
  final Event event;
  final DateTime emittedAt;
  final int subscriberCount;

  const EventRecord({
    required this.event,
    required this.emittedAt,
    required this.subscriberCount,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventRecord &&
        other.event == event &&
        other.emittedAt == emittedAt &&
        other.subscriberCount == subscriberCount;
  }

  @override
  int get hashCode => Object.hash(event, emittedAt, subscriberCount);
}