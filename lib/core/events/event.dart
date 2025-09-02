/// Base class for all events in the system
abstract class Event {
  final String id;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  Event({
    String? id,
    DateTime? timestamp,
    this.metadata = const {},
  })  : id = id ?? _generateEventId(),
        timestamp = timestamp ?? DateTime.now();

  static String _generateEventId() {
    return 'evt_${DateTime.now().millisecondsSinceEpoch}_${Object().hashCode}';
  }
}

/// System event for internal application events
class SystemEvent extends Event {
  final String type;
  final Map<String, dynamic> data;

  SystemEvent({
    required this.type,
    this.data = const {},
    super.id,
    super.timestamp,
    super.metadata,
  });
}

/// Application lifecycle events
class AppLifecycleEvent extends SystemEvent {
  AppLifecycleEvent({
    required String type,
    Map<String, dynamic> data = const {},
    super.id,
    super.timestamp,
    super.metadata,
  }) : super(type: type, data: data);
}

/// Plugin lifecycle events
class PluginLifecycleEvent extends SystemEvent {
  PluginLifecycleEvent({
    required String type,
    Map<String, dynamic> data = const {},
    super.id,
    super.timestamp,
    super.metadata,
  }) : super(type: type, data: data);
}

/// System event types
class SystemEventType {
  static const String applicationStarted = 'application.started';
  static const String applicationStopped = 'application.stopped';
  static const String pluginLoaded = 'plugin.loaded';
  static const String pluginUnloaded = 'plugin.unloaded';
}

/// User action event
class UserActionEvent extends Event {
  final String action;
  final Map<String, dynamic> parameters;
  final String? source;

  UserActionEvent({
    required this.action,
    this.parameters = const {},
    this.source,
    super.id,
    super.timestamp,
    super.metadata,
  });
}

/// Error event for error handling
class ErrorEvent extends Event {
  final String message;
  final String severity;
  final String? source;
  final String? context;
  final dynamic error;

  ErrorEvent({
    this.message = '',
    required this.severity,
    this.source,
    this.context,
    this.error,
    super.id,
    super.timestamp,
    super.metadata,
  });
}

/// Error severity levels
class ErrorSeverity {
  static const String info = 'info';
  static const String warning = 'warning';
  static const String error = 'error';
  static const String critical = 'critical';
}

/// Event priority levels
enum EventPriority {
  low,
  normal,
  high,
  critical,
}

/// Base class for events with priority
abstract class PrioritizedEvent extends Event {
  final EventPriority priority;

  PrioritizedEvent({
    this.priority = EventPriority.normal,
    super.id,
    super.timestamp,
    super.metadata,
  });
}