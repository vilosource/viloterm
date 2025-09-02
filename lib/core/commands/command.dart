import 'command_result.dart';

/// Abstract base class for all commands in the system.
/// 
/// Commands encapsulate user actions and operations that can be executed,
/// undone, and tracked. They follow the Command Pattern for consistent
/// handling of all user interactions.
abstract class Command {
  /// Unique identifier for this command
  String get id;
  
  /// Human-readable name for display in UI
  String get name;
  
  /// Detailed description of what this command does
  String get description;
  
  /// Category for grouping commands (e.g., 'edit', 'view', 'file')
  String get category;
  
  /// Keyboard shortcuts that trigger this command
  List<String> get shortcuts;
  
  /// Whether this command can be undone
  bool get canUndo;
  
  /// Whether this command can currently be executed
  bool get canExecute;

  /// Execute the command with given parameters
  Future<CommandResult> execute(Map<String, dynamic> parameters);
  
  /// Undo the previous execution of this command
  Future<CommandResult> undo();
  
  /// Validate parameters before execution (throws if invalid)
  Future<void> validate(Map<String, dynamic> parameters);
}