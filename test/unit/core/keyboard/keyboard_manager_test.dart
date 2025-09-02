import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/key_sequence.dart';
import 'package:viloterm/core/keyboard/key_context.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/commands/command_executor.dart';

// Mock classes for testing
class MockCommandExecutor extends CommandExecutor {
  String? lastExecutedCommand;
  Map<String, dynamic>? lastParameters;
  
  MockCommandExecutor() : super(
    MockCommandRegistry(), 
    MockEventBus(), 
    MockUndoRedoManager()
  );
  
  @override
  Future<bool> executeCommand(String commandId, {Map<String, dynamic>? parameters}) async {
    lastExecutedCommand = commandId;
    lastParameters = parameters;
    return true;
  }
}

class MockRawKeyDownEvent extends RawKeyDownEvent {
  final LogicalKeyboardKey logicalKey;
  final bool isControlPressed;
  final bool isAltPressed;
  final bool isShiftPressed;
  final bool isMetaPressed;
  
  MockRawKeyDownEvent({
    required this.logicalKey,
    this.isControlPressed = false,
    this.isAltPressed = false,
    this.isShiftPressed = false,
    this.isMetaPressed = false,
  }) : super(
    data: MockRawKeyEventData(
      logicalKey: logicalKey,
      isControlPressed: isControlPressed,
      isAltPressed: isAltPressed,
      isShiftPressed: isShiftPressed,
      isMetaPressed: isMetaPressed,
    ),
  );
}

class MockRawKeyEventData extends RawKeyEventData {
  final LogicalKeyboardKey logicalKey;
  final bool isControlPressed;
  final bool isAltPressed;
  final bool isShiftPressed;
  final bool isMetaPressed;
  
  MockRawKeyEventData({
    required this.logicalKey,
    this.isControlPressed = false,
    this.isAltPressed = false,
    this.isShiftPressed = false,
    this.isMetaPressed = false,
  });
  
  @override
  String get keyLabel => logicalKey.keyLabel;
  
  @override
  KeyboardSide? getModifierSide(ModifierKey key) {
    // Return any side for simplicity in tests
    return KeyboardSide.any;
  }
  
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
  PhysicalKeyboardKey get physicalKey => PhysicalKeyboardKey.findKeyByKeyId(logicalKey.keyId) ?? PhysicalKeyboardKey.none;
}

// Mock services
class MockCommandRegistry {}
class MockEventBus {}
class MockUndoRedoManager {}

void main() {
  group('KeyboardManager Registration', () {
    late KeyboardManager keyboardManager;
    late MockCommandExecutor mockCommandExecutor;
    
    setUp(() {
      mockCommandExecutor = MockCommandExecutor();
      ServiceLocator.instance.registerSingleton<CommandExecutor>(mockCommandExecutor);
      keyboardManager = KeyboardManager();
    });
    
    tearDown(() {
      ServiceLocator.instance.reset();
    });
    
    test('should register and retrieve key bindings', () {
      final binding = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      );
      
      keyboardManager.registerKeyBinding(binding);
      
      final registered = keyboardManager.getBinding('Ctrl+S');
      expect(registered, equals(binding));
    });
    
    test('should prevent duplicate binding registration', () {
      final binding = KeyBinding(
        id: 'duplicate-test',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      );
      
      keyboardManager.registerKeyBinding(binding);
      
      expect(
        () => keyboardManager.registerKeyBinding(binding),
        throwsA(isA<KeyBindingConflictException>()),
      );
    });
    
    test('should detect and handle conflicts with priority resolution', () {
      final binding1 = KeyBinding(
        id: 'binding1',
        commandId: 'command1',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
        priority: BindingPriority.normal,
      );
      
      final binding2 = KeyBinding(
        id: 'binding2',
        commandId: 'command2',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
        priority: BindingPriority.high,
      );
      
      keyboardManager.registerKeyBinding(binding1);
      keyboardManager.registerKeyBinding(binding2);
      
      final active = keyboardManager.getBinding('Ctrl+S');
      expect(active?.id, equals('binding2')); // Higher priority wins
      
      final shadowed = keyboardManager.getShadowedBindings('Ctrl+S');
      expect(shadowed, contains(binding1));
    });
    
    test('should unregister key bindings', () {
      final binding = KeyBinding(
        id: 'removable-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyD,
          ctrl: true,
        ),
      );
      
      keyboardManager.registerKeyBinding(binding);
      expect(keyboardManager.getBinding('Ctrl+D'), isNotNull);
      
      keyboardManager.unregisterKeyBinding('removable-binding');
      expect(keyboardManager.getBinding('Ctrl+D'), isNull);
    });
    
    test('should list all registered bindings', () {
      final binding1 = KeyBinding(
        id: 'binding1',
        commandId: 'command1',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyA, ctrl: true),
      );
      
      final binding2 = KeyBinding(
        id: 'binding2',
        commandId: 'command2',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyB, ctrl: true),
      );
      
      keyboardManager.registerKeyBinding(binding1);
      keyboardManager.registerKeyBinding(binding2);
      
      final allBindings = keyboardManager.getAllBindings();
      expect(allBindings, hasLength(2));
      expect(allBindings, contains(binding1));
      expect(allBindings, contains(binding2));
    });
  });

  group('KeyboardManager Event Handling', () {
    late KeyboardManager keyboardManager;
    late MockCommandExecutor mockCommandExecutor;
    
    setUp(() {
      mockCommandExecutor = MockCommandExecutor();
      ServiceLocator.instance.registerSingleton<CommandExecutor>(mockCommandExecutor);
      keyboardManager = KeyboardManager();
    });
    
    tearDown(() {
      ServiceLocator.instance.reset();
    });
    
    test('should execute command for matching key event', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'save-binding',
        commandId: 'file.save',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      ));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyS,
        isControlPressed: true,
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('file.save'));
    });
    
    test('should return false for unmatched key events', () async {
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyZ,
        isControlPressed: true,
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      
      expect(handled, isFalse);
      expect(mockCommandExecutor.lastExecutedCommand, isNull);
    });
    
    test('should ignore key up events', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      ));
      
      // Mock key up event (not key down)
      final event = RawKeyUpEvent(
        data: MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyS,
          isControlPressed: true,
        ),
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      
      expect(handled, isFalse);
      expect(mockCommandExecutor.lastExecutedCommand, isNull);
    });
    
    test('should handle multiple modifier keys', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'multi-modifier',
        commandId: 'test.multimodifier',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyF,
          ctrl: true,
          alt: true,
          shift: true,
        ),
      ));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyF,
        isControlPressed: true,
        isAltPressed: true,
        isShiftPressed: true,
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('test.multimodifier'));
    });
    
    test('should pass parameters to command execution', () async {
      final parameters = {'arg1': 'value1', 'arg2': 42};
      
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'param-binding',
        commandId: 'command.withparams',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyP,
          ctrl: true,
        ),
        parameters: parameters,
      ));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyP,
        isControlPressed: true,
      );
      
      await keyboardManager.handleKeyEvent(event);
      
      expect(mockCommandExecutor.lastParameters, equals(parameters));
    });
  });

  group('KeyboardManager Key Sequences', () {
    late KeyboardManager keyboardManager;
    late MockCommandExecutor mockCommandExecutor;
    
    setUp(() {
      mockCommandExecutor = MockCommandExecutor();
      ServiceLocator.instance.registerSingleton<CommandExecutor>(mockCommandExecutor);
      keyboardManager = KeyboardManager();
    });
    
    tearDown(() {
      ServiceLocator.instance.reset();
    });
    
    test('should handle key sequences', () async {
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'comment-sequence',
        commandId: 'editor.commentLine',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]),
      ));
      
      // First key in sequence
      final event1 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      );
      
      var handled = await keyboardManager.handleKeyEvent(event1);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, isNull); // Not executed yet
      
      // Second key in sequence
      final event2 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyC,
        isControlPressed: true,
      );
      
      handled = await keyboardManager.handleKeyEvent(event2);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('editor.commentLine'));
    });
    
    test('should timeout incomplete sequences', () async {
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'timeout-sequence',
        commandId: 'test.timeout',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyT, ctrl: true),
        ]),
        timeoutMs: 1000,
      ));
      
      // Start sequence
      final event1 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      );
      
      await keyboardManager.handleKeyEvent(event1);
      expect(keyboardManager.isSequenceActive, isTrue);
      
      // Wait for timeout
      await Future.delayed(Duration(milliseconds: 1100));
      
      expect(keyboardManager.isSequenceActive, isFalse);
    });
    
    test('should cancel sequence on unmatched key', () async {
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'cancel-sequence',
        commandId: 'test.cancel',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]),
      ));
      
      // Start sequence
      final event1 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      );
      
      await keyboardManager.handleKeyEvent(event1);
      expect(keyboardManager.isSequenceActive, isTrue);
      
      // Wrong key - should cancel sequence
      final event2 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyX,
        isControlPressed: true,
      );
      
      await keyboardManager.handleKeyEvent(event2);
      expect(keyboardManager.isSequenceActive, isFalse);
    });
    
    test('should handle nested sequences', () async {
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'nested-short',
        commandId: 'short.sequence',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        ]),
      ));
      
      keyboardManager.registerKeySequence(KeySequenceBinding(
        id: 'nested-long',
        commandId: 'long.sequence',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyL, ctrl: true),
        ]),
      ));
      
      // Should prefer longer sequence when both match
      final event1 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      );
      
      var handled = await keyboardManager.handleKeyEvent(event1);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, isNull); // Waiting for potential longer sequence
      
      final event2 = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyL,
        isControlPressed: true,
      );
      
      handled = await keyboardManager.handleKeyEvent(event2);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('long.sequence'));
    });
  });

  group('KeyboardManager Context Evaluation', () {
    late KeyboardManager keyboardManager;
    late MockCommandExecutor mockCommandExecutor;
    
    setUp(() {
      mockCommandExecutor = MockCommandExecutor();
      ServiceLocator.instance.registerSingleton<CommandExecutor>(mockCommandExecutor);
      keyboardManager = KeyboardManager();
    });
    
    tearDown(() {
      ServiceLocator.instance.reset();
    });
    
    test('should evaluate context for conditional bindings', () {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'editor-only',
        commandId: 'editor.format',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyF,
          alt: true,
          shift: true,
        ),
        when: 'editorFocus',
      ));
      
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'terminal-only',
        commandId: 'terminal.clear',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyF,
          alt: true,
          shift: true,
        ),
        when: 'terminalFocus',
      ));
      
      // With editor context
      keyboardManager.setContext(KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
      }));
      
      var binding = keyboardManager.getActiveBinding('Alt+Shift+F');
      expect(binding?.commandId, equals('editor.format'));
      
      // With terminal context
      keyboardManager.setContext(KeyContext({
        'editorFocus': false,
        'terminalFocus': true,
      }));
      
      binding = keyboardManager.getActiveBinding('Alt+Shift+F');
      expect(binding?.commandId, equals('terminal.clear'));
    });
    
    test('should handle complex context expressions', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'complex-context',
        commandId: 'editor.advancedFeature',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyA,
          ctrl: true,
        ),
        when: 'editorFocus && !readOnlyMode && languageId == "dart"',
      ));
      
      // Matching context
      keyboardManager.setContext(KeyContext({
        'editorFocus': true,
        'readOnlyMode': false,
        'languageId': 'dart',
      }));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyA,
        isControlPressed: true,
      );
      
      var handled = await keyboardManager.handleKeyEvent(event);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('editor.advancedFeature'));
      
      // Reset for next test
      mockCommandExecutor.lastExecutedCommand = null;
      
      // Non-matching context
      keyboardManager.setContext(KeyContext({
        'editorFocus': true,
        'readOnlyMode': true, // This should prevent execution
        'languageId': 'dart',
      }));
      
      handled = await keyboardManager.handleKeyEvent(event);
      expect(handled, isFalse);
      expect(mockCommandExecutor.lastExecutedCommand, isNull);
    });
    
    test('should fall back to global bindings when context bindings do not match', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'context-specific',
        commandId: 'specific.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyG,
          ctrl: true,
        ),
        when: 'specialMode',
      ));
      
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'global-binding',
        commandId: 'global.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyG,
          ctrl: true,
        ),
        // No when clause - global
      ));
      
      // Context that doesn't match the specific binding
      keyboardManager.setContext(KeyContext({
        'specialMode': false,
      }));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyG,
        isControlPressed: true,
      );
      
      final handled = await keyboardManager.handleKeyEvent(event);
      expect(handled, isTrue);
      expect(mockCommandExecutor.lastExecutedCommand, equals('global.command'));
    });
  });

  group('KeyboardManager Customization', () {
    late KeyboardManager keyboardManager;
    
    setUp(() {
      keyboardManager = KeyboardManager();
    });
    
    test('should load user bindings from configuration', () async {
      final userConfig = '''
      {
        "bindings": [
          {
            "id": "user-binding-1",
            "commandId": "user.command1",
            "key": "Ctrl+Alt+U",
            "when": null
          },
          {
            "id": "user-binding-2", 
            "commandId": "user.command2",
            "key": "Ctrl+Shift+U",
            "when": "editorFocus"
          }
        ]
      }
      ''';
      
      await keyboardManager.loadUserBindingsFromJson(userConfig);
      
      final binding1 = keyboardManager.getBinding('Ctrl+Alt+U');
      expect(binding1?.commandId, equals('user.command1'));
      expect(binding1?.source, equals(BindingSource.user));
      
      final binding2 = keyboardManager.getBinding('Ctrl+Shift+U');
      expect(binding2?.commandId, equals('user.command2'));
      expect(binding2?.when, equals('editorFocus'));
    });
    
    test('should save user bindings to configuration', () async {
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'user-custom',
        commandId: 'custom.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyC,
          ctrl: true,
          alt: true,
        ),
        source: BindingSource.user,
      ));
      
      final json = await keyboardManager.saveUserBindingsToJson();
      
      expect(json, contains('user-custom'));
      expect(json, contains('custom.command'));
      expect(json, contains('Ctrl+Alt+C'));
    });
    
    test('should reset to default bindings', () {
      // Add some user bindings
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'user-binding',
        commandId: 'user.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyU, ctrl: true),
        source: BindingSource.user,
      ));
      
      expect(keyboardManager.getBinding('Ctrl+U'), isNotNull);
      
      keyboardManager.resetToDefaults();
      
      // User bindings should be removed
      final userBindings = keyboardManager.getAllBindings()
          .where((b) => b.source == BindingSource.user)
          .toList();
      
      expect(userBindings, isEmpty);
    });
    
    test('should handle binding source priorities', () {
      // Default binding
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'default-binding',
        commandId: 'default.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyP, ctrl: true),
        source: BindingSource.default_,
        priority: BindingPriority.normal,
      ));
      
      // User override
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'user-override',
        commandId: 'user.override',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyP, ctrl: true),
        source: BindingSource.user,
        priority: BindingPriority.user,
      ));
      
      final activeBinding = keyboardManager.getBinding('Ctrl+P');
      expect(activeBinding?.commandId, equals('user.override'));
      expect(activeBinding?.source, equals(BindingSource.user));
    });
  });

  group('KeyboardManager Error Handling', () {
    late KeyboardManager keyboardManager;
    
    setUp(() {
      keyboardManager = KeyboardManager();
    });
    
    test('should handle invalid key combinations gracefully', () {
      expect(
        () => keyboardManager.registerKeyBinding(KeyBinding(
          id: 'invalid-binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey(0x00000000), // Invalid key
          ),
        )),
        throwsA(isA<InvalidKeyBindingException>()),
      );
    });
    
    test('should handle malformed context expressions', () {
      expect(
        () => keyboardManager.registerKeyBinding(KeyBinding(
          id: 'bad-context',
          commandId: 'test.command',
          keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
          when: 'invalid && & syntax', // Malformed expression
        )),
        throwsA(isA<InvalidContextExpressionException>()),
      );
    });
    
    test('should handle command execution failures gracefully', () async {
      // Mock service to return failing command executor
      final failingExecutor = MockCommandExecutor();
      failingExecutor.executeCommand = (commandId, {parameters}) async {
        throw Exception('Command execution failed');
      };
      
      ServiceLocator.instance.registerSingleton<CommandExecutor>(failingExecutor);
      
      keyboardManager.registerKeyBinding(KeyBinding(
        id: 'failing-command',
        commandId: 'failing.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyF, ctrl: true),
      ));
      
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyF,
        isControlPressed: true,
      );
      
      // Should not throw, but handle gracefully
      final handled = await keyboardManager.handleKeyEvent(event);
      expect(handled, isTrue); // Event was recognized and attempted
    });
  });
}

// Exception classes that should be defined in the implementation
class KeyBindingConflictException implements Exception {
  final String message;
  KeyBindingConflictException(this.message);
  
  @override
  String toString() => 'KeyBindingConflictException: $message';
}

class InvalidKeyBindingException implements Exception {
  final String message;
  InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}

class InvalidContextExpressionException implements Exception {
  final String message;
  InvalidContextExpressionException(this.message);
  
  @override
  String toString() => 'InvalidContextExpressionException: $message';
}

// Additional test-specific classes
class KeySequenceBinding {
  final String id;
  final String commandId;
  final KeySequence sequence;
  final int? timeoutMs;
  
  KeySequenceBinding({
    required this.id,
    required this.commandId,
    required this.sequence,
    this.timeoutMs,
  });
}