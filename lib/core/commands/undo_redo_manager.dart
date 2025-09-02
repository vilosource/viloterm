import 'command_context.dart';
import 'command_result.dart';
import 'command_registry.dart';

class UndoRedoManager {
  final int maxHistorySize;
  final List<CommandContext> _undoStack = [];
  final List<CommandContext> _redoStack = [];
  CommandRegistry? _commandRegistry;

  UndoRedoManager({this.maxHistorySize = 50});

  void setCommandRegistry(CommandRegistry registry) {
    _commandRegistry = registry;
  }

  void addCommand(CommandContext context) {
    _undoStack.add(context);
    _redoStack.clear();
    
    while (_undoStack.length > maxHistorySize) {
      _undoStack.removeAt(0);
    }
  }

  Future<CommandResult?> undo() async {
    if (_undoStack.isEmpty) return null;

    final context = _undoStack.removeLast();
    final command = _commandRegistry?.getCommand(context.commandId);

    if (command == null) {
      return CommandResult(
        success: false,
        error: 'Command not found: ${context.commandId}',
        executionTime: const Duration(milliseconds: 1),
      );
    }

    try {
      final result = await command.undo();
      if (result.success) {
        _redoStack.add(context);
      }
      return result;
    } catch (e) {
      return CommandResult(
        success: false,
        error: e.toString(),
        executionTime: const Duration(milliseconds: 1),
      );
    }
  }

  Future<CommandResult?> redo() async {
    if (_redoStack.isEmpty) return null;

    final context = _redoStack.removeLast();
    final command = _commandRegistry?.getCommand(context.commandId);

    if (command == null) {
      return CommandResult(
        success: false,
        error: 'Command not found: ${context.commandId}',
        executionTime: const Duration(milliseconds: 1),
      );
    }

    try {
      final result = await command.execute(context.parameters);
      if (result.success) {
        _undoStack.add(context);
      }
      return result;
    } catch (e) {
      return CommandResult(
        success: false,
        error: e.toString(),
        executionTime: const Duration(milliseconds: 1),
      );
    }
  }

  bool canUndo() => _undoStack.isNotEmpty;
  bool canRedo() => _redoStack.isNotEmpty;

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }

  void createCheckpoint(String name) {
    // Implementation for checkpoints can be added later
  }
}