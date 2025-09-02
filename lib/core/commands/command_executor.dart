import 'command_registry.dart';
import 'command_context.dart';
import 'command_result.dart';
import 'undo_redo_manager.dart';
import '../events/event_bus.dart';
import '../events/event.dart';

class CommandExecutor {
  final CommandRegistry _registry;
  final EventBus _eventBus;
  final UndoRedoManager _undoManager;

  CommandExecutor(this._registry, this._eventBus, this._undoManager) {
    _undoManager.setCommandRegistry(_registry);
  }

  Future<CommandResult> execute(CommandContext context) async {
    final stopwatch = Stopwatch()..start();
    
    _eventBus.emit(CommandExecutionStartedEvent(context.commandId, context.timestamp));

    CommandResult result;
    try {
      result = await _executeCommand(context, stopwatch);
    } catch (e) {
      result = CommandResult(
        success: false,
        error: e.toString(),
        executionTime: stopwatch.elapsed,
      );
    }

    _emitCompletionEvent(context.commandId, result);
    return result;
  }

  Future<CommandResult> _executeCommand(CommandContext context, Stopwatch stopwatch) async {
    final command = _registry.getCommand(context.commandId);
    if (command == null) {
      return CommandResult(
        success: false,
        error: 'Command not found: ${context.commandId}',
        executionTime: stopwatch.elapsed,
      );
    }

    if (!command.canExecute) {
      return CommandResult(
        success: false,
        error: 'Command cannot be executed: ${context.commandId}',
        executionTime: stopwatch.elapsed,
      );
    }

    await command.validate(context.parameters);
    final result = await command.execute(context.parameters);

    if (result.success && command.canUndo) {
      _undoManager.addCommand(context);
    }

    return result;
  }

  void _emitCompletionEvent(String commandId, CommandResult result) {
    _eventBus.emit(CommandExecutionCompletedEvent(
      commandId: commandId,
      success: result.success,
      error: result.error,
      executionTime: result.executionTime,
    ));
  }

  Future<CommandResult> executeWithProgress(
    CommandContext context,
    void Function(double progress, String? message) onProgress,
  ) async {
    final updatedContext = CommandContext(
      commandId: context.commandId,
      parameters: {...context.parameters, 'onProgress': onProgress},
      timestamp: context.timestamp,
    );
    return execute(updatedContext);
  }

  bool canExecute(String commandId) {
    return _registry.isCommandAvailable(commandId);
  }
}

class CommandExecutionStartedEvent extends SystemEvent {
  CommandExecutionStartedEvent(String commandId, DateTime timestamp) : super(
    type: 'command.execution.started',
    data: {'commandId': commandId, 'startedAt': timestamp.toIso8601String()},
  );
}

class CommandExecutionCompletedEvent extends SystemEvent {
  CommandExecutionCompletedEvent({
    required String commandId,
    required bool success,
    String? error,
    required Duration executionTime,
  }) : super(
    type: 'command.execution.completed',
    data: {
      'commandId': commandId,
      'success': success,
      'error': error,
      'executionTimeMs': executionTime.inMilliseconds,
    },
  );
}