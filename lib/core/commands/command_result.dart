class CommandResult {
  final bool success;
  final String? error;
  final Duration executionTime;
  final Map<String, dynamic>? data;

  const CommandResult({
    required this.success,
    this.error,
    required this.executionTime,
    this.data,
  });
}