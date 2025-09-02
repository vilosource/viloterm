import 'command.dart';
import '../events/event_bus.dart';

class CommandRegistry {
  final EventBus _eventBus;
  final Map<String, Command> _commands = {};

  CommandRegistry(this._eventBus);

  void registerCommand(Command command) {
    if (_commands.containsKey(command.id)) {
      throw StateError('Command with ID ${command.id} is already registered');
    }
    _commands[command.id] = command;
    _eventBus.emit(CommandRegisteredEvent(command.id));
  }

  void unregisterCommand(String commandId) {
    if (_commands.containsKey(commandId)) {
      _commands.remove(commandId);
      _eventBus.emit(CommandUnregisteredEvent(commandId));
    }
  }

  Command? getCommand(String commandId) {
    return _commands[commandId];
  }

  List<Command> getAllCommands() {
    return _commands.values.toList();
  }

  List<Command> getCommandsByCategory(String category) {
    return _commands.values
        .where((command) => command.category == category)
        .toList();
  }

  bool isCommandAvailable(String commandId) {
    final command = _commands[commandId];
    return command != null && command.canExecute;
  }
}

class CommandRegisteredEvent {
  final String commandId;
  CommandRegisteredEvent(this.commandId);
}

class CommandUnregisteredEvent {
  final String commandId;
  CommandUnregisteredEvent(this.commandId);
}