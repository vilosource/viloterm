import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/key_context.dart';

void main() {
  group('KeyBinding Creation', () {
    test('should create key binding with required fields', () {
      final keyCombination = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      );
      
      final binding = KeyBinding(
        id: 'save-binding',
        commandId: 'file.save',
        keyCombination: keyCombination,
      );
      
      expect(binding.id, equals('save-binding'));
      expect(binding.commandId, equals('file.save'));
      expect(binding.keyCombination, equals(keyCombination));
      expect(binding.when, isNull);
      expect(binding.parameters, isEmpty);
      expect(binding.source, equals(BindingSource.default_));
      expect(binding.priority, equals(BindingPriority.normal));
      expect(binding.description, isNull);
    });
    
    test('should create key binding with all optional fields', () {
      final keyCombination = KeyCombination(
        key: LogicalKeyboardKey.keyF,
        alt: true,
        shift: true,
      );
      
      final parameters = {'arg1': 'value1', 'arg2': 42};
      
      final binding = KeyBinding(
        id: 'format-binding',
        commandId: 'editor.format',
        keyCombination: keyCombination,
        when: 'editorFocus && !readOnlyMode',
        parameters: parameters,
        source: BindingSource.user,
        priority: BindingPriority.high,
        description: 'Format document with custom settings',
      );
      
      expect(binding.id, equals('format-binding'));
      expect(binding.commandId, equals('editor.format'));
      expect(binding.keyCombination, equals(keyCombination));
      expect(binding.when, equals('editorFocus && !readOnlyMode'));
      expect(binding.parameters, equals(parameters));
      expect(binding.source, equals(BindingSource.user));
      expect(binding.priority, equals(BindingPriority.high));
      expect(binding.description, equals('Format document with custom settings'));
    });
  });

  group('KeyBinding Key Generation', () {
    test('should generate key without context', () {
      final binding = KeyBinding(
        id: 'simple-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        ),
      );
      
      expect(binding.toKey(), equals('Ctrl+S:global'));
    });
    
    test('should generate key with context', () {
      final binding = KeyBinding(
        id: 'context-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyF,
          alt: true,
        ),
        when: 'editorFocus',
      );
      
      expect(binding.toKey(), equals('Alt+F:editorFocus'));
    });
    
    test('should generate key with complex context', () {
      final binding = KeyBinding(
        id: 'complex-context',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyE,
          ctrl: true,
          shift: true,
        ),
        when: 'editorFocus && languageId == "dart"',
      );
      
      expect(binding.toKey(), equals('Ctrl+Shift+E:editorFocus && languageId == "dart"'));
    });
  });

  group('KeyBinding Context Matching', () {
    test('should match global binding (no when clause)', () {
      final binding = KeyBinding(
        id: 'global-binding',
        commandId: 'global.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyG),
      );
      
      final context = KeyContext({'editorFocus': true, 'languageId': 'dart'});
      
      expect(binding.matchesContext(context), isTrue);
    });
    
    test('should match simple boolean context', () {
      final binding = KeyBinding(
        id: 'editor-binding',
        commandId: 'editor.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyE),
        when: 'editorFocus',
      );
      
      final matchingContext = KeyContext({'editorFocus': true});
      final nonMatchingContext = KeyContext({'editorFocus': false});
      
      expect(binding.matchesContext(matchingContext), isTrue);
      expect(binding.matchesContext(nonMatchingContext), isFalse);
    });
    
    test('should match negated boolean context', () {
      final binding = KeyBinding(
        id: 'not-readonly-binding',
        commandId: 'edit.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyX),
        when: '!readOnlyMode',
      );
      
      final editableContext = KeyContext({'readOnlyMode': false});
      final readOnlyContext = KeyContext({'readOnlyMode': true});
      
      expect(binding.matchesContext(editableContext), isTrue);
      expect(binding.matchesContext(readOnlyContext), isFalse);
    });
    
    test('should match AND expressions', () {
      final binding = KeyBinding(
        id: 'and-binding',
        commandId: 'complex.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyA),
        when: 'editorFocus && !readOnlyMode',
      );
      
      final matchingContext = KeyContext({
        'editorFocus': true,
        'readOnlyMode': false,
      });
      
      final nonMatchingContext1 = KeyContext({
        'editorFocus': false,
        'readOnlyMode': false,
      });
      
      final nonMatchingContext2 = KeyContext({
        'editorFocus': true,
        'readOnlyMode': true,
      });
      
      expect(binding.matchesContext(matchingContext), isTrue);
      expect(binding.matchesContext(nonMatchingContext1), isFalse);
      expect(binding.matchesContext(nonMatchingContext2), isFalse);
    });
    
    test('should match OR expressions', () {
      final binding = KeyBinding(
        id: 'or-binding',
        commandId: 'flexible.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyO),
        when: 'editorFocus || terminalFocus',
      );
      
      final editorContext = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
      });
      
      final terminalContext = KeyContext({
        'editorFocus': false,
        'terminalFocus': true,
      });
      
      final bothContext = KeyContext({
        'editorFocus': true,
        'terminalFocus': true,
      });
      
      final neitherContext = KeyContext({
        'editorFocus': false,
        'terminalFocus': false,
      });
      
      expect(binding.matchesContext(editorContext), isTrue);
      expect(binding.matchesContext(terminalContext), isTrue);
      expect(binding.matchesContext(bothContext), isTrue);
      expect(binding.matchesContext(neitherContext), isFalse);
    });
    
    test('should match equality expressions', () {
      final binding = KeyBinding(
        id: 'language-binding',
        commandId: 'language.specific',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyL),
        when: 'languageId == "dart"',
      );
      
      final dartContext = KeyContext({'languageId': 'dart'});
      final javaContext = KeyContext({'languageId': 'java'});
      
      expect(binding.matchesContext(dartContext), isTrue);
      expect(binding.matchesContext(javaContext), isFalse);
    });
    
    test('should match inequality expressions', () {
      final binding = KeyBinding(
        id: 'not-dart-binding',
        commandId: 'other.language',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyN),
        when: 'languageId != "dart"',
      );
      
      final dartContext = KeyContext({'languageId': 'dart'});
      final javaContext = KeyContext({'languageId': 'java'});
      
      expect(binding.matchesContext(dartContext), isFalse);
      expect(binding.matchesContext(javaContext), isTrue);
    });
    
    test('should match complex expressions with parentheses', () {
      final binding = KeyBinding(
        id: 'complex-binding',
        commandId: 'complex.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyC),
        when: '(editorFocus || terminalFocus) && !readOnlyMode && languageId == "dart"',
      );
      
      final matchingContext = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
        'readOnlyMode': false,
        'languageId': 'dart',
      });
      
      final nonMatchingContext = KeyContext({
        'editorFocus': false,
        'terminalFocus': false,
        'readOnlyMode': false,
        'languageId': 'dart',
      });
      
      expect(binding.matchesContext(matchingContext), isTrue);
      expect(binding.matchesContext(nonMatchingContext), isFalse);
    });
    
    test('should handle missing context variables', () {
      final binding = KeyBinding(
        id: 'missing-var-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyM),
        when: 'undefinedVariable',
      );
      
      final context = KeyContext({'editorFocus': true});
      
      // Missing variables should be treated as false
      expect(binding.matchesContext(context), isFalse);
    });
  });

  group('KeyBinding Validation', () {
    test('should validate required fields', () {
      expect(
        () => KeyBinding(
          id: '',
          commandId: 'test.command',
          keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
        ),
        throwsA(isA<ArgumentError>()),
      );
      
      expect(
        () => KeyBinding(
          id: 'test-binding',
          commandId: '',
          keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
    
    test('should validate context expressions', () {
      expect(
        () => KeyBinding(
          id: 'invalid-context',
          commandId: 'test.command',
          keyCombination: KeyCombination(key: LogicalKeyboardKey.keyI),
          when: 'invalid && & syntax', // Malformed expression
        ),
        throwsA(isA<InvalidContextExpressionException>()),
      );
    });
    
    test('should validate key combination', () {
      expect(
        () => KeyBinding(
          id: 'invalid-key',
          commandId: 'test.command',
          keyCombination: KeyCombination(key: LogicalKeyboardKey(0x00000000)),
        ),
        throwsA(isA<InvalidKeyBindingException>()),
      );
    });
    
    test('should accept valid bindings', () {
      expect(
        () => KeyBinding(
          id: 'valid-binding',
          commandId: 'valid.command',
          keyCombination: KeyCombination(key: LogicalKeyboardKey.keyV, ctrl: true),
          when: 'editorFocus && !readOnlyMode',
        ),
        returnsNormally,
      );
    });
  });

  group('KeyBinding Equality and Hashing', () {
    test('should be equal for same properties', () {
      final binding1 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT, ctrl: true),
        when: 'testContext',
      );
      
      final binding2 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT, ctrl: true),
        when: 'testContext',
      );
      
      expect(binding1, equals(binding2));
      expect(binding1.hashCode, equals(binding2.hashCode));
    });
    
    test('should not be equal for different IDs', () {
      final binding1 = KeyBinding(
        id: 'binding1',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
      );
      
      final binding2 = KeyBinding(
        id: 'binding2',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
      );
      
      expect(binding1, isNot(equals(binding2)));
    });
    
    test('should not be equal for different key combinations', () {
      final binding1 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyA),
      );
      
      final binding2 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyB),
      );
      
      expect(binding1, isNot(equals(binding2)));
    });
    
    test('should not be equal for different contexts', () {
      final binding1 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
        when: 'context1',
      );
      
      final binding2 = KeyBinding(
        id: 'test-binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyT),
        when: 'context2',
      );
      
      expect(binding1, isNot(equals(binding2)));
    });
  });

  group('KeyBinding Serialization', () {
    test('should convert to JSON', () {
      final binding = KeyBinding(
        id: 'serialize-test',
        commandId: 'test.serialize',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
          alt: true,
        ),
        when: 'editorFocus',
        parameters: {'param1': 'value1', 'param2': 42},
        source: BindingSource.user,
        priority: BindingPriority.high,
        description: 'Test serialization',
      );
      
      final json = binding.toJson();
      
      expect(json['id'], equals('serialize-test'));
      expect(json['commandId'], equals('test.serialize'));
      expect(json['key'], equals('Ctrl+Alt+S'));
      expect(json['when'], equals('editorFocus'));
      expect(json['parameters'], equals({'param1': 'value1', 'param2': 42}));
      expect(json['source'], equals('user'));
      expect(json['priority'], equals('high'));
      expect(json['description'], equals('Test serialization'));
    });
    
    test('should create from JSON', () {
      final json = {
        'id': 'deserialize-test',
        'commandId': 'test.deserialize',
        'key': 'Ctrl+Shift+D',
        'when': 'terminalFocus',
        'parameters': {'arg': 'value'},
        'source': 'user',
        'priority': 'normal',
        'description': 'Test deserialization',
      };
      
      final binding = KeyBinding.fromJson(json);
      
      expect(binding.id, equals('deserialize-test'));
      expect(binding.commandId, equals('test.deserialize'));
      expect(binding.keyCombination.ctrl, isTrue);
      expect(binding.keyCombination.shift, isTrue);
      expect(binding.keyCombination.key, equals(LogicalKeyboardKey.keyD));
      expect(binding.when, equals('terminalFocus'));
      expect(binding.parameters, equals({'arg': 'value'}));
      expect(binding.source, equals(BindingSource.user));
      expect(binding.priority, equals(BindingPriority.normal));
      expect(binding.description, equals('Test deserialization'));
    });
    
    test('should handle minimal JSON', () {
      final json = {
        'id': 'minimal-test',
        'commandId': 'test.minimal',
        'key': 'F1',
      };
      
      final binding = KeyBinding.fromJson(json);
      
      expect(binding.id, equals('minimal-test'));
      expect(binding.commandId, equals('test.minimal'));
      expect(binding.keyCombination.key, equals(LogicalKeyboardKey.f1));
      expect(binding.when, isNull);
      expect(binding.parameters, isEmpty);
      expect(binding.source, equals(BindingSource.default_));
      expect(binding.priority, equals(BindingPriority.normal));
      expect(binding.description, isNull);
    });
  });

  group('KeyBinding Copying', () {
    test('should copy with overrides', () {
      final original = KeyBinding(
        id: 'original',
        commandId: 'original.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyO),
        when: 'originalContext',
        source: BindingSource.default_,
        priority: BindingPriority.normal,
      );
      
      final copied = original.copyWith(
        id: 'copied',
        source: BindingSource.user,
        priority: BindingPriority.high,
      );
      
      expect(copied.id, equals('copied'));
      expect(copied.commandId, equals('original.command')); // Unchanged
      expect(copied.keyCombination, equals(original.keyCombination)); // Unchanged
      expect(copied.when, equals('originalContext')); // Unchanged
      expect(copied.source, equals(BindingSource.user)); // Changed
      expect(copied.priority, equals(BindingPriority.high)); // Changed
    });
    
    test('should copy without changes when no overrides provided', () {
      final original = KeyBinding(
        id: 'original',
        commandId: 'original.command',
        keyCombination: KeyCombination(key: LogicalKeyboardKey.keyO),
      );
      
      final copied = original.copyWith();
      
      expect(copied, equals(original));
      expect(copied, isNot(same(original))); // Different instance
    });
  });
}

// Exception classes that should be defined in the implementation
class InvalidContextExpressionException implements Exception {
  final String message;
  InvalidContextExpressionException(this.message);
  
  @override
  String toString() => 'InvalidContextExpressionException: $message';
}

class InvalidKeyBindingException implements Exception {
  final String message;
  InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}