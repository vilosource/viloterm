class CommandContext {
  final String commandId;
  final Map<String, dynamic> parameters;
  final DateTime timestamp;

  CommandContext({
    required this.commandId,
    required this.parameters,
    required this.timestamp,
  });
}