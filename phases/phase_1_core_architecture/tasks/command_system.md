# P1T006: Command System Core

## Task Overview

**Task ID**: P1T006  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T005 (Event Bus), P1T001 (Service Locator)  
**Estimated Hours**: 16 hours  
**Priority**: High  
**Status**: NEW

## Objective

Implement a comprehensive command system that enables action execution, undo/redo functionality, and command palette integration, following the Command pattern for all user actions.

## Architecture Alignment

This task supports the VSCode-like architecture by:
- Providing a unified command execution system
- Enabling command palette functionality
- Supporting keyboard shortcuts and menu integration
- Facilitating plugin-contributed commands

## Requirements

### Functional Requirements

1. **Command Definition**
   - Command interface with execute/undo/redo
   - Command metadata (id, title, category, icon)
   - Command parameters and validation
   - Async command support

2. **Command Execution**
   - Command registry and discovery
   - Context-aware execution
   - Command chaining and composition
   - Progress reporting for long operations

3. **Undo/Redo System**
   - Command history stack
   - Undo/redo with limits
   - Transactional command groups
   - Selective undo capability

4. **Command Palette Integration**
   - Command search and filtering
   - Recent commands tracking
   - Command suggestions
   - Keyboard navigation

### Non-Functional Requirements

- **Performance**: <10ms command execution overhead
- **Memory**: Configurable history size
- **Extensibility**: Plugin command registration
- **Testing**: Command simulation and validation

## API Design

### Command System Core

```dart
// lib/core/commands/command.dart
abstract class Command {
  String get id;
  String get title;
  String? get category;
  IconData? get icon;
  String? get description;
  List<String> get keywords;
  
  // Execution context
  bool canExecute(CommandContext context);
  Future<CommandResult> execute(CommandContext context);
  
  // Undo/Redo support
  bool get isUndoable => false;
  Future<CommandResult> undo(CommandContext context) {
    throw UnsupportedError('Command $id does not support undo');
  }
  Future<CommandResult> redo(CommandContext context) => execute(context);
  
  // Validation
  ValidationResult validate(CommandContext context) {
    return ValidationResult.success();
  }
}

// lib/core/commands/command_manager.dart
class CommandManager implements ICommandService {
  final _registry = <String, Command>{};
  final _history = CommandHistory();
  final _eventBus = ServiceLocator.get<IEventBus>();
  final _executionQueue = Queue<CommandExecution>();
  
  // Command registration
  void registerCommand(Command command) {
    if (_registry.containsKey(command.id)) {
      throw CommandException('Command ${command.id} already registered');
    }
    _registry[command.id] = command;
    _eventBus.emit(CommandRegisteredEvent(command));
  }
  
  void unregisterCommand(String commandId) {
    final command = _registry.remove(commandId);
    if (command != null) {
      _eventBus.emit(CommandUnregisteredEvent(command));
    }
  }
  
  Command? getCommand(String commandId) => _registry[commandId];
  
  List<Command> getAllCommands() => List.unmodifiable(_registry.values);
  
  List<Command> searchCommands(String query) {
    final lowerQuery = query.toLowerCase();
    return _registry.values.where((cmd) {
      return cmd.title.toLowerCase().contains(lowerQuery) ||
             cmd.keywords.any((k) => k.toLowerCase().contains(lowerQuery)) ||
             (cmd.description?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }
  
  // Command execution
  Future<CommandResult> executeCommand(
    String commandId, {
    Map<String, dynamic>? parameters,
    CommandContext? context,
  }) async {
    final command = _registry[commandId];
    if (command == null) {
      throw CommandNotFoundException(commandId);
    }
    
    context ??= CommandContext(parameters: parameters ?? {});
    
    if (!command.canExecute(context)) {
      return CommandResult.cannotExecute(
        'Command $commandId cannot execute in current context',
      );
    }
    
    final validation = command.validate(context);
    if (!validation.isValid) {
      return CommandResult.validationFailed(validation.errors);
    }
    
    final execution = CommandExecution(
      command: command,
      context: context,
      timestamp: DateTime.now(),
    );
    
    _executionQueue.add(execution);
    _eventBus.emit(CommandExecutingEvent(command, context));
    
    try {
      final result = await command.execute(context);
      
      if (result.success && command.isUndoable) {
        _history.add(execution);
      }
      
      _eventBus.emit(CommandExecutedEvent(command, result));
      return result;
      
    } catch (error, stackTrace) {
      final result = CommandResult.error(error, stackTrace);
      _eventBus.emit(CommandFailedEvent(command, error));
      return result;
    } finally {
      _executionQueue.remove(execution);
    }
  }
  
  // Undo/Redo
  Future<CommandResult> undo() async {
    final execution = _history.getLastUndoable();
    if (execution == null) {
      return CommandResult.nothingToUndo();
    }
    
    _eventBus.emit(CommandUndoingEvent(execution.command));
    
    try {
      final result = await execution.command.undo(execution.context);
      if (result.success) {
        _history.moveToRedo(execution);
      }
      _eventBus.emit(CommandUndoneEvent(execution.command, result));
      return result;
    } catch (error, stackTrace) {
      return CommandResult.error(error, stackTrace);
    }
  }
  
  Future<CommandResult> redo() async {
    final execution = _history.getLastRedoable();
    if (execution == null) {
      return CommandResult.nothingToRedo();
    }
    
    _eventBus.emit(CommandRedoingEvent(execution.command));
    
    try {
      final result = await execution.command.redo(execution.context);
      if (result.success) {
        _history.moveToUndo(execution);
      }
      _eventBus.emit(CommandRedoneEvent(execution.command, result));
      return result;
    } catch (error, stackTrace) {
      return CommandResult.error(error, stackTrace);
    }
  }
  
  // Command groups for transactions
  Future<CommandResult> executeTransaction(
    List<String> commandIds,
    CommandContext context,
  ) async {
    final transaction = CommandTransaction();
    
    for (final commandId in commandIds) {
      final result = await executeCommand(commandId, context: context);
      transaction.addResult(result);
      
      if (!result.success) {
        await transaction.rollback();
        return CommandResult.transactionFailed(commandId, result);
      }
    }
    
    await transaction.commit();
    return CommandResult.success(data: transaction.results);
  }
}

// lib/core/commands/command_context.dart
class CommandContext {
  final Map<String, dynamic> parameters;
  final Map<String, dynamic> metadata;
  final BuildContext? uiContext;
  final CancellationToken? cancellationToken;
  
  CommandContext({
    this.parameters = const {},
    this.metadata = const {},
    this.uiContext,
    this.cancellationToken,
  });
  
  T? getParameter<T>(String key) => parameters[key] as T?;
  
  T getRequiredParameter<T>(String key) {
    final value = parameters[key];
    if (value == null) {
      throw CommandParameterException('Missing required parameter: $key');
    }
    return value as T;
  }
  
  bool hasParameter(String key) => parameters.containsKey(key);
  
  CommandContext copyWith({
    Map<String, dynamic>? parameters,
    Map<String, dynamic>? metadata,
  }) {
    return CommandContext(
      parameters: parameters ?? this.parameters,
      metadata: metadata ?? this.metadata,
      uiContext: uiContext,
      cancellationToken: cancellationToken,
    );
  }
}

// lib/core/commands/command_result.dart
class CommandResult {
  final bool success;
  final dynamic data;
  final String? message;
  final List<String> errors;
  final Duration? executionTime;
  
  const CommandResult({
    required this.success,
    this.data,
    this.message,
    this.errors = const [],
    this.executionTime,
  });
  
  factory CommandResult.success({
    dynamic data,
    String? message,
    Duration? executionTime,
  }) {
    return CommandResult(
      success: true,
      data: data,
      message: message,
      executionTime: executionTime,
    );
  }
  
  factory CommandResult.failure({
    String? message,
    List<String> errors = const [],
  }) {
    return CommandResult(
      success: false,
      message: message,
      errors: errors,
    );
  }
}
```

### Command History Management

```dart
// lib/core/commands/command_history.dart
class CommandHistory {
  final int maxSize;
  final _undoStack = <CommandExecution>[];
  final _redoStack = <CommandExecution>[];
  
  CommandHistory({this.maxSize = 100});
  
  void add(CommandExecution execution) {
    _undoStack.add(execution);
    _redoStack.clear(); // Clear redo stack on new command
    
    if (_undoStack.length > maxSize) {
      _undoStack.removeAt(0);
    }
  }
  
  CommandExecution? getLastUndoable() {
    if (_undoStack.isEmpty) return null;
    return _undoStack.last;
  }
  
  CommandExecution? getLastRedoable() {
    if (_redoStack.isEmpty) return null;
    return _redoStack.last;
  }
  
  void moveToRedo(CommandExecution execution) {
    _undoStack.remove(execution);
    _redoStack.add(execution);
  }
  
  void moveToUndo(CommandExecution execution) {
    _redoStack.remove(execution);
    _undoStack.add(execution);
  }
  
  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }
  
  List<CommandExecution> getHistory({int? limit}) {
    final history = [..._undoStack];
    if (limit != null && history.length > limit) {
      return history.sublist(history.length - limit);
    }
    return history;
  }
}
```

## TDD Development Phases

### 1. **Analysis & Design** (2 hours)
   - [ ] Study VSCode command system
   - [ ] Design command execution flow
   - [ ] Plan undo/redo architecture
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (3 hours) - **TDD Phase**
   - [ ] Write failing tests for command registration
   - [ ] Write failing tests for command execution
   - [ ] Write failing tests for undo/redo operations
   - [ ] Write failing tests for command transactions
   - [ ] Write failing tests for command search
   - [ ] Create mock commands for testing
   - [ ] Validate 100% test coverage

### 3. **TDD Implementation** (8 hours)
   - [ ] **RED**: Create Command interface and base classes
   - [ ] **GREEN**: Implement command registration
   - [ ] **RED-GREEN**: Add command execution with context
   - [ ] **RED-GREEN**: Implement undo/redo system
   - [ ] **RED-GREEN**: Add command transactions
   - [ ] **REFACTOR**: Optimize command lookup
   - [ ] **REFACTOR**: Improve error handling

### 4. **Integration Testing** (2 hours)
   - [ ] Test with Event Bus integration
   - [ ] Command palette integration testing
   - [ ] Performance benchmarking
   - [ ] Memory usage validation

### 5. **Documentation & Validation** (1 hour)
   - [ ] Create command development guide
   - [ ] Document command patterns
   - [ ] Validate acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/core/commands/command_manager_test.dart

group('CommandManager Registration', () {
  late CommandManager commandManager;
  
  setUp(() {
    commandManager = CommandManager();
  });
  
  test('should register and retrieve commands', () {
    final command = MockCommand(
      id: 'test.command',
      title: 'Test Command',
    );
    
    commandManager.registerCommand(command);
    
    expect(commandManager.getCommand('test.command'), equals(command));
    expect(commandManager.getAllCommands(), contains(command));
  });
  
  test('should prevent duplicate command registration', () {
    final command1 = MockCommand(id: 'duplicate', title: 'Command 1');
    final command2 = MockCommand(id: 'duplicate', title: 'Command 2');
    
    commandManager.registerCommand(command1);
    
    expect(
      () => commandManager.registerCommand(command2),
      throwsA(isA<CommandException>()),
    );
  });
  
  test('should search commands by title and keywords', () {
    commandManager.registerCommand(MockCommand(
      id: 'file.open',
      title: 'Open File',
      keywords: ['open', 'file', 'load'],
    ));
    
    commandManager.registerCommand(MockCommand(
      id: 'file.save',
      title: 'Save File',
      keywords: ['save', 'file', 'write'],
    ));
    
    commandManager.registerCommand(MockCommand(
      id: 'edit.copy',
      title: 'Copy',
      keywords: ['copy', 'clipboard'],
    ));
    
    final fileCommands = commandManager.searchCommands('file');
    expect(fileCommands, hasLength(2));
    expect(fileCommands.map((c) => c.id), 
           containsAll(['file.open', 'file.save']));
    
    final saveCommands = commandManager.searchCommands('save');
    expect(saveCommands, hasLength(1));
    expect(saveCommands.first.id, equals('file.save'));
  });
});

group('CommandManager Execution', () {
  late CommandManager commandManager;
  late MockCommand command;
  
  setUp(() {
    commandManager = CommandManager();
    command = MockCommand(
      id: 'test.execute',
      title: 'Test Execute',
      isUndoable: true,
    );
    commandManager.registerCommand(command);
  });
  
  test('should execute command with context', () async {
    final context = CommandContext(
      parameters: {'value': 42},
    );
    
    final result = await commandManager.executeCommand(
      'test.execute',
      context: context,
    );
    
    expect(result.success, isTrue);
    expect(command.executeCount, equals(1));
    expect(command.lastContext?.parameters['value'], equals(42));
  });
  
  test('should validate command before execution', () async {
    command.validationResult = ValidationResult.failure(['Invalid input']);
    
    final result = await commandManager.executeCommand('test.execute');
    
    expect(result.success, isFalse);
    expect(result.errors, contains('Invalid input'));
    expect(command.executeCount, equals(0));
  });
  
  test('should check canExecute before execution', () async {
    command.canExecuteResult = false;
    
    final result = await commandManager.executeCommand('test.execute');
    
    expect(result.success, isFalse);
    expect(result.message, contains('cannot execute'));
    expect(command.executeCount, equals(0));
  });
});

group('CommandManager Undo/Redo', () {
  late CommandManager commandManager;
  late MockUndoableCommand command;
  
  setUp(() {
    commandManager = CommandManager();
    command = MockUndoableCommand(id: 'test.undoable');
    commandManager.registerCommand(command);
  });
  
  test('should undo last command', () async {
    await commandManager.executeCommand('test.undoable');
    expect(command.executeCount, equals(1));
    expect(command.undoCount, equals(0));
    
    final undoResult = await commandManager.undo();
    
    expect(undoResult.success, isTrue);
    expect(command.undoCount, equals(1));
  });
  
  test('should redo after undo', () async {
    await commandManager.executeCommand('test.undoable');
    await commandManager.undo();
    
    final redoResult = await commandManager.redo();
    
    expect(redoResult.success, isTrue);
    expect(command.executeCount, equals(2)); // Initial + redo
  });
  
  test('should clear redo stack on new command', () async {
    await commandManager.executeCommand('test.undoable');
    await commandManager.undo();
    
    // Execute new command
    await commandManager.executeCommand('test.undoable');
    
    // Try to redo - should have nothing
    final redoResult = await commandManager.redo();
    
    expect(redoResult.success, isFalse);
    expect(redoResult.message, contains('nothing to redo'));
  });
});

group('CommandManager Transactions', () {
  late CommandManager commandManager;
  
  setUp(() {
    commandManager = CommandManager();
    
    commandManager.registerCommand(MockCommand(
      id: 'step1',
      title: 'Step 1',
    ));
    
    commandManager.registerCommand(MockCommand(
      id: 'step2',
      title: 'Step 2',
    ));
    
    commandManager.registerCommand(MockCommand(
      id: 'step3',
      title: 'Step 3',
      shouldFail: true,
    ));
  });
  
  test('should execute transaction successfully', () async {
    final result = await commandManager.executeTransaction(
      ['step1', 'step2'],
      CommandContext(),
    );
    
    expect(result.success, isTrue);
    expect((result.data as List), hasLength(2));
  });
  
  test('should rollback transaction on failure', () async {
    final result = await commandManager.executeTransaction(
      ['step1', 'step2', 'step3'],
      CommandContext(),
    );
    
    expect(result.success, isFalse);
    expect(result.message, contains('step3'));
    // Verify rollback occurred
  });
});
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: Command registration and discovery working
- [ ] **FAC002**: Context-aware command execution
- [ ] **FAC003**: Undo/redo system fully functional
- [ ] **FAC004**: Command transactions with rollback
- [ ] **FAC005**: Command search and filtering

### Quality Acceptance Criteria

- [ ] **QAC001**: >90% test coverage
- [ ] **QAC002**: All commands properly validated
- [ ] **QAC003**: Complete API documentation
- [ ] **QAC004**: Performance benchmarks met
- [ ] **QAC005**: Memory-efficient history management

### Performance Criteria

- [ ] Command execution overhead: <10ms
- [ ] Command search: <5ms for 1000 commands
- [ ] Undo/redo operation: <5ms
- [ ] History memory: <100KB for 100 commands

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Complex undo/redo logic | High | Medium | Comprehensive testing, clear patterns |
| Memory issues with history | Medium | Low | Configurable limits, cleanup |
| Command conflicts | Medium | Medium | Namespace conventions, validation |

## Dependencies

### Technical Dependencies
- P1T005: Event Bus (for command events)
- P1T001: Service Locator (for registration)
- Flutter framework

### Knowledge Dependencies
- Command pattern
- VSCode command palette
- Undo/redo algorithms

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 2h | High |
| Test Design | 3h | High |
| TDD Implementation | 8h | Medium |
| Integration Testing | 2h | High |
| Documentation | 1h | High |
| **Total** | **16h** | **Medium** |

## Success Metrics

- All user actions use command system
- <10ms command execution overhead
- Zero data loss from failed undo/redo
- >95% command discovery accuracy
- Command palette response <100ms

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft