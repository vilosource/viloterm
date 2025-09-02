import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/commands/command.dart';
import 'package:viloterm/core/commands/command_result.dart';
import 'package:viloterm/core/commands/command_context.dart';

// Test command for testing
class TestCommand extends Command {
  bool _executed = false;
  bool _undone = false;
  Map<String, dynamic>? _lastParameters;
  
  @override
  String get id => 'test-command';
  
  @override
  String get name => 'Test Command';
  
  @override
  String get description => 'A test command for unit testing';
  
  @override
  String get category => 'test';
  
  @override
  List<String> get shortcuts => ['Ctrl+T'];
  
  @override
  bool get canUndo => true;
  
  @override
  bool get canExecute => true;
  
  bool get wasExecuted => _executed;
  bool get wasUndone => _undone;
  Map<String, dynamic>? get lastParameters => _lastParameters;
  
  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    await validate(parameters);
    _executed = true;
    _lastParameters = parameters;
    
    return CommandResult(
      success: true,
      executionTime: const Duration(milliseconds: 10),
      data: {'result': 'executed'},
    );
  }
  
  @override
  Future<CommandResult> undo() async {
    if (!_executed) {
      return CommandResult(
        success: false,
        error: 'Cannot undo command that was not executed',
        executionTime: const Duration(milliseconds: 5),
      );
    }
    
    _undone = true;
    _executed = false;
    
    return CommandResult(
      success: true,
      executionTime: const Duration(milliseconds: 8),
      data: {'result': 'undone'},
    );
  }
  
  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    if (parameters.containsKey('invalid')) {
      throw ArgumentError('Invalid parameter provided');
    }
  }
}

// Command that cannot be undone
class NonUndoableCommand extends Command {
  @override
  String get id => 'non-undoable';
  
  @override
  String get name => 'Non-Undoable Command';
  
  @override
  String get description => 'A command that cannot be undone';
  
  @override
  String get category => 'system';
  
  @override
  List<String> get shortcuts => [];
  
  @override
  bool get canUndo => false;
  
  @override
  bool get canExecute => true;
  
  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    return CommandResult(
      success: true,
      executionTime: const Duration(milliseconds: 5),
    );
  }
  
  @override
  Future<CommandResult> undo() async {
    throw UnsupportedError('This command cannot be undone');
  }
  
  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    // No validation needed
  }
}

// Command that fails execution
class FailingCommand extends Command {
  @override
  String get id => 'failing-command';
  
  @override
  String get name => 'Failing Command';
  
  @override
  String get description => 'A command that always fails';
  
  @override
  String get category => 'test';
  
  @override
  List<String> get shortcuts => [];
  
  @override
  bool get canUndo => true;
  
  @override
  bool get canExecute => true;
  
  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    return CommandResult(
      success: false,
      error: 'Command execution failed',
      executionTime: const Duration(milliseconds: 1),
    );
  }
  
  @override
  Future<CommandResult> undo() async {
    return CommandResult(
      success: false,
      error: 'Undo failed',
      executionTime: const Duration(milliseconds: 1),
    );
  }
  
  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    // No validation
  }
}

void main() {
  group('Command Base Class', () {
    late TestCommand command;
    
    setUp(() {
      command = TestCommand();
    });
    
    test('should have correct metadata', () {
      expect(command.id, equals('test-command'));
      expect(command.name, equals('Test Command'));
      expect(command.description, equals('A test command for unit testing'));
      expect(command.category, equals('test'));
      expect(command.shortcuts, contains('Ctrl+T'));
      expect(command.canUndo, isTrue);
      expect(command.canExecute, isTrue);
    });
    
    test('should execute command with parameters', () async {
      final parameters = {'param1': 'value1', 'param2': 42};
      
      final result = await command.execute(parameters);
      
      expect(result.success, isTrue);
      expect(result.error, isNull);
      expect(result.data?['result'], equals('executed'));
      expect(result.executionTime.inMilliseconds, greaterThan(0));
      expect(command.wasExecuted, isTrue);
      expect(command.lastParameters, equals(parameters));
    });
    
    test('should undo command successfully', () async {
      // Execute first
      await command.execute({'test': true});
      expect(command.wasExecuted, isTrue);
      
      // Then undo
      final result = await command.undo();
      
      expect(result.success, isTrue);
      expect(result.error, isNull);
      expect(result.data?['result'], equals('undone'));
      expect(command.wasUndone, isTrue);
      expect(command.wasExecuted, isFalse);
    });
    
    test('should fail to undo if not executed', () async {
      final result = await command.undo();
      
      expect(result.success, isFalse);
      expect(result.error, contains('Cannot undo command that was not executed'));
    });
    
    test('should validate parameters', () async {
      // Valid parameters should not throw
      await expectLater(
        command.validate({'valid': true}),
        completes,
      );
      
      // Invalid parameters should throw
      await expectLater(
        command.validate({'invalid': true}),
        throwsArgumentError,
      );
    });
    
    test('should handle execution timing', () async {
      final stopwatch = Stopwatch()..start();
      final result = await command.execute({'test': true});
      stopwatch.stop();
      
      expect(result.executionTime.inMilliseconds, lessThanOrEqualTo(stopwatch.elapsedMilliseconds));
      expect(result.executionTime.inMilliseconds, greaterThan(0));
    });
  });
  
  group('Non-Undoable Command', () {
    late NonUndoableCommand command;
    
    setUp(() {
      command = NonUndoableCommand();
    });
    
    test('should indicate it cannot be undone', () {
      expect(command.canUndo, isFalse);
    });
    
    test('should execute successfully', () async {
      final result = await command.execute({});
      
      expect(result.success, isTrue);
      expect(result.error, isNull);
    });
    
    test('should throw when attempting to undo', () async {
      await expectLater(
        command.undo(),
        throwsUnsupportedError,
      );
    });
  });
  
  group('Failing Command', () {
    late FailingCommand command;
    
    setUp(() {
      command = FailingCommand();
    });
    
    test('should fail execution', () async {
      final result = await command.execute({});
      
      expect(result.success, isFalse);
      expect(result.error, equals('Command execution failed'));
    });
    
    test('should fail undo', () async {
      final result = await command.undo();
      
      expect(result.success, isFalse);
      expect(result.error, equals('Undo failed'));
    });
  });
}