import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/commands/command_registry.dart';
import 'package:viloterm/core/commands/command.dart';
import 'package:viloterm/core/commands/command_result.dart';
import 'package:viloterm/core/events/event_bus.dart';

// Mock command for testing
class MockCommand extends Command {
  final String _id;
  final String _name;
  final String _category;
  final bool _canExecute;
  
  MockCommand({
    required String id,
    required String name,
    String category = 'test',
    bool canExecute = true,
  }) : _id = id, _name = name, _category = category, _canExecute = canExecute;
  
  @override
  String get id => _id;
  
  @override
  String get name => _name;
  
  @override
  String get description => 'Mock command for testing';
  
  @override
  String get category => _category;
  
  @override
  List<String> get shortcuts => [];
  
  @override
  bool get canUndo => true;
  
  @override
  bool get canExecute => _canExecute;
  
  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    return CommandResult(
      success: true,
      executionTime: const Duration(milliseconds: 1),
    );
  }
  
  @override
  Future<CommandResult> undo() async {
    return CommandResult(
      success: true,
      executionTime: const Duration(milliseconds: 1),
    );
  }
  
  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    // No validation
  }
}

void main() {
  group('CommandRegistry', () {
    late CommandRegistry registry;
    late EventBus eventBus;
    late MockCommand command1;
    late MockCommand command2;
    late MockCommand command3;
    
    setUp(() {
      eventBus = EventBus();
      registry = CommandRegistry(eventBus);
      
      command1 = MockCommand(
        id: 'command1',
        name: 'First Command',
        category: 'edit',
      );
      
      command2 = MockCommand(
        id: 'command2',
        name: 'Second Command',
        category: 'edit',
      );
      
      command3 = MockCommand(
        id: 'command3',
        name: 'Third Command',
        category: 'view',
        canExecute: false,
      );
    });
    
    tearDown(() {
      eventBus.dispose();
    });
    
    test('should register command successfully', () {
      registry.registerCommand(command1);
      
      expect(registry.getCommand('command1'), equals(command1));
      expect(registry.getAllCommands(), contains(command1));
    });
    
    test('should prevent duplicate command registration', () {
      registry.registerCommand(command1);
      
      // Registering same command again should throw
      expect(
        () => registry.registerCommand(command1),
        throwsStateError,
      );
      
      // Different command with same ID should also throw
      final duplicateId = MockCommand(
        id: 'command1',
        name: 'Different Name',
      );
      
      expect(
        () => registry.registerCommand(duplicateId),
        throwsStateError,
      );
    });
    
    test('should unregister command successfully', () {
      registry.registerCommand(command1);
      expect(registry.getCommand('command1'), isNotNull);
      
      registry.unregisterCommand('command1');
      
      expect(registry.getCommand('command1'), isNull);
      expect(registry.getAllCommands(), isNot(contains(command1)));
    });
    
    test('should handle unregistering non-existent command gracefully', () {
      expect(
        () => registry.unregisterCommand('non-existent'),
        returnsNormally,
      );
    });
    
    test('should get commands by category', () {
      registry.registerCommand(command1); // edit category
      registry.registerCommand(command2); // edit category
      registry.registerCommand(command3); // view category
      
      final editCommands = registry.getCommandsByCategory('edit');
      final viewCommands = registry.getCommandsByCategory('view');
      final emptyCommands = registry.getCommandsByCategory('non-existent');
      
      expect(editCommands, hasLength(2));
      expect(editCommands, contains(command1));
      expect(editCommands, contains(command2));
      
      expect(viewCommands, hasLength(1));
      expect(viewCommands, contains(command3));
      
      expect(emptyCommands, isEmpty);
    });
    
    test('should get all registered commands', () {
      expect(registry.getAllCommands(), isEmpty);
      
      registry.registerCommand(command1);
      registry.registerCommand(command2);
      registry.registerCommand(command3);
      
      final allCommands = registry.getAllCommands();
      
      expect(allCommands, hasLength(3));
      expect(allCommands, contains(command1));
      expect(allCommands, contains(command2));
      expect(allCommands, contains(command3));
    });
    
    test('should check command availability', () {
      registry.registerCommand(command1); // canExecute = true
      registry.registerCommand(command3); // canExecute = false
      
      expect(registry.isCommandAvailable('command1'), isTrue);
      expect(registry.isCommandAvailable('command3'), isFalse);
      expect(registry.isCommandAvailable('non-existent'), isFalse);
    });
    
    test('should return null for non-existent command', () {
      expect(registry.getCommand('non-existent'), isNull);
    });
    
    test('should handle empty registry operations', () {
      expect(registry.getAllCommands(), isEmpty);
      expect(registry.getCommandsByCategory('any'), isEmpty);
      expect(registry.getCommand('any'), isNull);
      expect(registry.isCommandAvailable('any'), isFalse);
    });
    
    test('should emit event when command is registered', () async {
      final events = <String>[];
      
      eventBus.subscribe<CommandRegisteredEvent>((event) {
        events.add(event.commandId);
      });
      
      registry.registerCommand(command1);
      
      await Future.microtask(() {});
      
      expect(events, contains('command1'));
    });
    
    test('should emit event when command is unregistered', () async {
      final events = <String>[];
      
      registry.registerCommand(command1);
      
      eventBus.subscribe<CommandUnregisteredEvent>((event) {
        events.add(event.commandId);
      });
      
      registry.unregisterCommand('command1');
      
      await Future.microtask(() {});
      
      expect(events, contains('command1'));
    });
    
    test('should handle commands with same name but different IDs', () {
      final cmd1 = MockCommand(id: 'cmd1', name: 'Same Name');
      final cmd2 = MockCommand(id: 'cmd2', name: 'Same Name');
      
      registry.registerCommand(cmd1);
      registry.registerCommand(cmd2);
      
      expect(registry.getCommand('cmd1'), equals(cmd1));
      expect(registry.getCommand('cmd2'), equals(cmd2));
      expect(registry.getAllCommands(), hasLength(2));
    });
    
    test('should support case-sensitive command IDs', () {
      final lowerCase = MockCommand(id: 'command', name: 'Lower Case');
      final upperCase = MockCommand(id: 'COMMAND', name: 'Upper Case');
      
      registry.registerCommand(lowerCase);
      registry.registerCommand(upperCase);
      
      expect(registry.getCommand('command'), equals(lowerCase));
      expect(registry.getCommand('COMMAND'), equals(upperCase));
    });
  });
}

// Event classes that should be defined in the implementation
class CommandRegisteredEvent {
  final String commandId;
  CommandRegisteredEvent(this.commandId);
}

class CommandUnregisteredEvent {
  final String commandId;
  CommandUnregisteredEvent(this.commandId);
}