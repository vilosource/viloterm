import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/key_sequence.dart';
import 'package:viloterm/core/keyboard/key_context.dart';
import 'package:viloterm/core/commands/command.dart';
import 'package:viloterm/core/commands/command_registry.dart';
import 'package:viloterm/core/commands/command_executor.dart';
import 'package:viloterm/core/events/event_bus.dart';
import 'package:viloterm/core/commands/undo_redo_manager.dart';
import 'package:viloterm/core/services/service_locator.dart';

void main() {
  group('Keyboard and Command System Integration', () {
    late KeyboardManager keyboardManager;
    late CommandRegistry commandRegistry;
    late CommandExecutor commandExecutor;
    late EventBus eventBus;
    late UndoRedoManager undoRedoManager;
    
    setUp(() {
      // Set up services
      ServiceLocator.instance.reset();
      
      eventBus = EventBus();
      undoRedoManager = UndoRedoManager();
      commandRegistry = CommandRegistry();
      commandExecutor = CommandExecutor(
        commandRegistry,
        eventBus,
        undoRedoManager,
      );
      
      ServiceLocator.instance.registerSingleton<CommandExecutor>(commandExecutor);
      
      keyboardManager = KeyboardManager();
    });
    
    tearDown(() {
      keyboardManager.dispose();
      ServiceLocator.instance.reset();
    });
    
    test('should execute command when key binding is triggered', () async {
      // Register a test command
      var commandExecuted = false;
      final testCommand = TestCommand(
        onExecute: () => commandExecuted = true,
      );
      commandRegistry.register(testCommand);
      
      // Register key binding
      keyboardManager.registerBinding(KeyBinding(
        id: 'test.binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      ));
      
      // Simulate key event
      final event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyS,
          isControlPressed: true,
        ),
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      
      expect(handled, isTrue);
      expect(commandExecuted, isTrue);
    });
    
    test('should respect context when executing commands', () async {
      // Register commands
      var editorCommandExecuted = false;
      var terminalCommandExecuted = false;
      
      commandRegistry.register(TestCommand(
        id: 'editor.save',
        onExecute: () => editorCommandExecuted = true,
      ));
      
      commandRegistry.register(TestCommand(
        id: 'terminal.save',
        onExecute: () => terminalCommandExecuted = true,
      ));
      
      // Register context-aware bindings
      keyboardManager.registerBinding(KeyBinding(
        id: 'editor.save.binding',
        commandId: 'editor.save',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
        when: 'editorFocus',
      ));
      
      keyboardManager.registerBinding(KeyBinding(
        id: 'terminal.save.binding',
        commandId: 'terminal.save',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
        when: 'terminalFocus',
      ));
      
      // Set context to editor
      keyboardManager.setContext(KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
      }));
      
      // Trigger key event
      final event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyS,
          isControlPressed: true,
        ),
      );
      
      await keyboardManager.handleKeyEvent(event);
      
      expect(editorCommandExecuted, isTrue);
      expect(terminalCommandExecuted, isFalse);
      
      // Reset and test with terminal context
      editorCommandExecuted = false;
      keyboardManager.setContext(KeyContext({
        'editorFocus': false,
        'terminalFocus': true,
      }));
      
      await keyboardManager.handleKeyEvent(event);
      
      expect(editorCommandExecuted, isFalse);
      expect(terminalCommandExecuted, isTrue);
    });
    
    test('should handle key sequences with commands', () async {
      // Register command
      var sequenceCommandExecuted = false;
      commandRegistry.register(TestCommand(
        id: 'editor.commentLine',
        onExecute: () => sequenceCommandExecuted = true,
      ));
      
      // Register key sequence
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'comment.sequence',
        commandId: 'editor.commentLine',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]),
      ));
      
      // First key
      final event1 = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyK,
          isControlPressed: true,
        ),
      );
      
      var handled = await keyboardManager.handleKeyEvent(event1);
      expect(handled, isTrue);
      expect(sequenceCommandExecuted, isFalse); // Not executed yet
      expect(keyboardManager.isSequenceActive, isTrue);
      
      // Second key - completes sequence
      final event2 = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyC,
          isControlPressed: true,
        ),
      );
      
      handled = await keyboardManager.handleKeyEvent(event2);
      expect(handled, isTrue);
      expect(sequenceCommandExecuted, isTrue);
      expect(keyboardManager.isSequenceActive, isFalse);
    });
    
    test('should handle command parameters from key bindings', () async {
      // Register parameterized command
      Map<String, dynamic>? receivedParams;
      commandRegistry.register(TestCommand(
        id: 'editor.goto',
        onExecute: () => true,
        onExecuteWithParams: (params) {
          receivedParams = params;
          return true;
        },
      ));
      
      // Register binding with parameters
      keyboardManager.registerBinding(KeyBinding(
        id: 'goto.top',
        commandId: 'editor.goto',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.home,
          ctrl: true,
        ),
        parameters: {
          'line': 0,
          'column': 0,
        },
      ));
      
      // Trigger key event
      final event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.home,
          isControlPressed: true,
        ),
      );
      
      await keyboardManager.handleKeyEvent(event);
      
      expect(receivedParams, isNotNull);
      expect(receivedParams!['line'], equals(0));
      expect(receivedParams!['column'], equals(0));
    });
    
    test('should handle priority conflicts correctly', () async {
      // Register commands
      var defaultExecuted = false;
      var userExecuted = false;
      
      commandRegistry.register(TestCommand(
        id: 'default.action',
        onExecute: () => defaultExecuted = true,
      ));
      
      commandRegistry.register(TestCommand(
        id: 'user.action',
        onExecute: () => userExecuted = true,
      ));
      
      // Register conflicting bindings with different priorities
      keyboardManager.registerBinding(KeyBinding(
        id: 'default.binding',
        commandId: 'default.action',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyP,
          ctrl: true,
        ),
        source: BindingSource.default_,
        priority: BindingPriority.normal,
      ));
      
      keyboardManager.registerBinding(KeyBinding(
        id: 'user.binding',
        commandId: 'user.action',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyP,
          ctrl: true,
        ),
        source: BindingSource.user,
        priority: BindingPriority.high,
      ));
      
      // Trigger key event
      final event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyP,
          isControlPressed: true,
        ),
      );
      
      await keyboardManager.handleKeyEvent(event);
      
      // User binding should win due to higher priority
      expect(userExecuted, isTrue);
      expect(defaultExecuted, isFalse);
    });
    
    test('should integrate with undo/redo system', () async {
      // Register undoable command
      var value = 0;
      final undoableCommand = TestUndoableCommand(
        onExecute: () => value++,
        onUndo: () => value--,
      );
      commandRegistry.register(undoableCommand);
      
      // Register key bindings for execute and undo
      keyboardManager.registerBinding(KeyBinding(
        id: 'increment',
        commandId: 'test.undoable',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyI,
          ctrl: true,
        ),
      ));
      
      commandRegistry.register(TestCommand(
        id: 'edit.undo',
        onExecute: () {
          undoRedoManager.undo();
          return true;
        },
      ));
      
      keyboardManager.registerBinding(KeyBinding(
        id: 'undo',
        commandId: 'edit.undo',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyZ,
          ctrl: true,
        ),
      ));
      
      // Execute command
      var event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyI,
          isControlPressed: true,
        ),
      );
      
      await keyboardManager.handleKeyEvent(event);
      expect(value, equals(1));
      
      // Undo via keyboard
      event = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyZ,
          isControlPressed: true,
        ),
      );
      
      await keyboardManager.handleKeyEvent(event);
      expect(value, equals(0));
    });
  });
}

// Test command implementation
class TestCommand extends Command {
  final String id;
  final String name;
  final String? description;
  final bool Function()? onExecute;
  final bool Function(Map<String, dynamic>)? onExecuteWithParams;
  
  TestCommand({
    this.id = 'test.command',
    this.name = 'Test Command',
    this.description,
    this.onExecute,
    this.onExecuteWithParams,
  });
  
  @override
  String get commandId => id;
  
  @override
  String get commandName => name;
  
  @override
  String? get commandDescription => description;
  
  @override
  Future<bool> execute({Map<String, dynamic>? parameters}) async {
    if (parameters != null && parameters.isNotEmpty && onExecuteWithParams != null) {
      return onExecuteWithParams!(parameters);
    }
    return onExecute?.call() ?? true;
  }
}

// Undoable test command
class TestUndoableCommand extends TestCommand {
  final void Function() onUndo;
  
  TestUndoableCommand({
    required void Function() onExecute,
    required this.onUndo,
  }) : super(
    id: 'test.undoable',
    name: 'Test Undoable',
    onExecute: () {
      onExecute();
      return true;
    },
  );
}

// Mock RawKeyEventData
class _MockRawKeyEventData extends RawKeyEventData {
  @override
  final LogicalKeyboardKey logicalKey;
  
  final bool isControlPressed;
  final bool isAltPressed;
  final bool isShiftPressed;
  final bool isMetaPressed;

  _MockRawKeyEventData({
    required this.logicalKey,
    this.isControlPressed = false,
    this.isAltPressed = false,
    this.isShiftPressed = false,
    this.isMetaPressed = false,
  });

  @override
  String get keyLabel => logicalKey.keyLabel;

  @override
  PhysicalKeyboardKey get physicalKey => PhysicalKeyboardKey.hyper;

  @override
  bool isModifierPressed(ModifierKey key, {KeyboardSide side = KeyboardSide.any}) {
    switch (key) {
      case ModifierKey.controlModifier:
        return isControlPressed;
      case ModifierKey.altModifier:
        return isAltPressed;
      case ModifierKey.shiftModifier:
        return isShiftPressed;
      case ModifierKey.metaModifier:
        return isMetaPressed;
      default:
        return false;
    }
  }

  @override
  KeyboardSide? getModifierSide(ModifierKey key) {
    return KeyboardSide.any;
  }
}