/// Configuration for the EventBus
class EventBusConfiguration {
  final bool enableHistory;
  final int maxHistorySize;
  final bool enableMetrics;
  final bool enableTypeChecking;
  final bool enableLogging;
  final bool enableDeadLetterQueue;
  final bool propagateErrors;
  final Duration eventTimeout;

  const EventBusConfiguration({
    this.enableHistory = true,
    this.maxHistorySize = 1000,
    this.enableMetrics = true,
    this.enableTypeChecking = true,
    this.enableLogging = false,
    this.enableDeadLetterQueue = true,
    this.propagateErrors = false,
    this.eventTimeout = const Duration(seconds: 5),
  });

  /// Default configuration
  static const EventBusConfiguration defaultConfig = EventBusConfiguration(
    eventTimeout: Duration(seconds: 5),
  );

  /// Configuration with history disabled
  static const EventBusConfiguration noHistory = EventBusConfiguration(
    enableHistory: false,
    maxHistorySize: 0,
  );

  /// Copy configuration with new values
  EventBusConfiguration copyWith({
    bool? enableHistory,
    int? maxHistorySize,
    bool? enableMetrics,
    bool? enableTypeChecking,
    bool? enableLogging,
    bool? enableDeadLetterQueue,
    bool? propagateErrors,
    Duration? eventTimeout,
  }) {
    return EventBusConfiguration(
      enableHistory: enableHistory ?? this.enableHistory,
      maxHistorySize: maxHistorySize ?? this.maxHistorySize,
      enableMetrics: enableMetrics ?? this.enableMetrics,
      enableTypeChecking: enableTypeChecking ?? this.enableTypeChecking,
      enableLogging: enableLogging ?? this.enableLogging,
      enableDeadLetterQueue: enableDeadLetterQueue ?? this.enableDeadLetterQueue,
      propagateErrors: propagateErrors ?? this.propagateErrors,
      eventTimeout: eventTimeout ?? this.eventTimeout,
    );
  }
}