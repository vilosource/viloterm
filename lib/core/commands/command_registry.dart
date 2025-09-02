import 'command.dart';
import '../events/event_bus.dart';
import '../events/event.dart';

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

  void clear() {
    _commands.clear();
  }
}

class CommandRegisteredEvent extends SystemEvent {
  CommandRegisteredEvent(String commandId) : super(
    type: 'command.registered',
    data: {'commandId': commandId},
  );
}

class CommandUnregisteredEvent extends SystemEvent {
  CommandUnregisteredEvent(String commandId) : super(
    type: 'command.unregistered', 
    data: {'commandId': commandId},
  );
}