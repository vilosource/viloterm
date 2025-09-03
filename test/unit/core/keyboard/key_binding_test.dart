import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/key_context.dart';

void main() {
  group('KeyBinding', () {
    group('creation and properties', () {
      test('should create key binding with required fields', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        expect(binding.id, equals('test.binding'));
        expect(binding.commandId, equals('test.command'));
        expect(binding.keyCombination.key, equals(LogicalKeyboardKey.keyS));
        expect(binding.keyCombination.ctrl, isTrue);
        expect(binding.when, isNull);
        expect(binding.parameters, isEmpty);
        expect(binding.source, equals(BindingSource.default_));
        expect(binding.priority, equals(BindingPriority.normal));
        expect(binding.description, isNull);
      });

      test('should create key binding with optional fields', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyF,
            alt: true,
            shift: true,
          ),
          when: 'editorFocus',
          parameters: {'mode': 'format'},
          source: BindingSource.user,
          priority: BindingPriority.high,
          description: 'Test binding',
        );
        
        expect(binding.when, equals('editorFocus'));
        expect(binding.parameters, equals({'mode': 'format'}));
        expect(binding.source, equals(BindingSource.user));
        expect(binding.priority, equals(BindingPriority.high));
        expect(binding.description, equals('Test binding'));
      });
    });

    group('toKey method', () {
      test('should generate key without context', () {
        final binding = KeyBinding(
          id: 'test.binding',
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
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyF,
            alt: true,
            shift: true,
          ),
          when: 'editorFocus',
        );
        
        expect(binding.toKey(), equals('Alt+Shift+F:editorFocus'));
      });
    });

    group('matchesContext method', () {
      test('should match global context (no when clause)', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        final context = KeyContext({
          'editorFocus': true,
          'terminalFocus': false,
        });
        
        expect(binding.matchesContext(context), isTrue);
      });

      test('should match when context condition is met', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyF,
            alt: true,
            shift: true,
          ),
          when: 'editorFocus',
        );
        
        final context = KeyContext({
          'editorFocus': true,
          'terminalFocus': false,
        });
        
        expect(binding.matchesContext(context), isTrue);
      });

      test('should not match when context condition is not met', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyF,
            alt: true,
            shift: true,
          ),
          when: 'editorFocus',
        );
        
        final context = KeyContext({
          'editorFocus': false,
          'terminalFocus': true,
        });
        
        expect(binding.matchesContext(context), isFalse);
      });

      test('should handle complex when expressions', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyF,
            ctrl: true,
          ),
          when: 'editorFocus && !readOnly',
        );
        
        var context = KeyContext({
          'editorFocus': true,
          'readOnly': false,
        });
        expect(binding.matchesContext(context), isTrue);
        
        context = KeyContext({
          'editorFocus': true,
          'readOnly': true,
        });
        expect(binding.matchesContext(context), isFalse);
        
        context = KeyContext({
          'editorFocus': false,
          'readOnly': false,
        });
        expect(binding.matchesContext(context), isFalse);
      });

      test('should handle OR expressions', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'editorFocus || terminalFocus',
        );
        
        var context = KeyContext({
          'editorFocus': true,
          'terminalFocus': false,
        });
        expect(binding.matchesContext(context), isTrue);
        
        context = KeyContext({
          'editorFocus': false,
          'terminalFocus': true,
        });
        expect(binding.matchesContext(context), isTrue);
        
        context = KeyContext({
          'editorFocus': false,
          'terminalFocus': false,
        });
        expect(binding.matchesContext(context), isFalse);
      });
    });

    group('copyWith method', () {
      test('should copy with modified fields', () {
        final original = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          source: BindingSource.default_,
          priority: BindingPriority.normal,
        );
        
        final modified = original.copyWith(
          source: BindingSource.user,
          priority: BindingPriority.high,
          description: 'Modified binding',
        );
        
        expect(modified.id, equals(original.id));
        expect(modified.commandId, equals(original.commandId));
        expect(modified.keyCombination, equals(original.keyCombination));
        expect(modified.source, equals(BindingSource.user));
        expect(modified.priority, equals(BindingPriority.high));
        expect(modified.description, equals('Modified binding'));
      });

      test('should preserve original when no changes', () {
        final original = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'editorFocus',
          parameters: {'test': 'value'},
          source: BindingSource.user,
          priority: BindingPriority.high,
          description: 'Test',
        );
        
        final copy = original.copyWith();
        
        expect(copy.id, equals(original.id));
        expect(copy.commandId, equals(original.commandId));
        expect(copy.keyCombination, equals(original.keyCombination));
        expect(copy.when, equals(original.when));
        expect(copy.parameters, equals(original.parameters));
        expect(copy.source, equals(original.source));
        expect(copy.priority, equals(original.priority));
        expect(copy.description, equals(original.description));
      });
    });

    group('fromJson and toJson', () {
      test('should serialize to JSON', () {
        final binding = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'editorFocus',
          parameters: {'mode': 'format'},
          source: BindingSource.user,
          priority: BindingPriority.high,
          description: 'Test binding',
        );
        
        final json = binding.toJson();
        
        expect(json['id'], equals('test.binding'));
        expect(json['commandId'], equals('test.command'));
        expect(json['keyCombination'], equals('Ctrl+S'));
        expect(json['when'], equals('editorFocus'));
        expect(json['parameters'], equals({'mode': 'format'}));
        expect(json['source'], equals('user'));
        expect(json['priority'], equals('high'));
        expect(json['description'], equals('Test binding'));
      });

      test('should deserialize from JSON', () {
        final json = {
          'id': 'test.binding',
          'commandId': 'test.command',
          'keyCombination': 'Ctrl+S',
          'when': 'editorFocus',
          'parameters': {'mode': 'format'},
          'source': 'user',
          'priority': 'high',
          'description': 'Test binding',
        };
        
        final binding = KeyBinding.fromJson(json);
        
        expect(binding.id, equals('test.binding'));
        expect(binding.commandId, equals('test.command'));
        expect(binding.keyCombination.key, equals(LogicalKeyboardKey.keyS));
        expect(binding.keyCombination.ctrl, isTrue);
        expect(binding.when, equals('editorFocus'));
        expect(binding.parameters, equals({'mode': 'format'}));
        expect(binding.source, equals(BindingSource.user));
        expect(binding.priority, equals(BindingPriority.high));
        expect(binding.description, equals('Test binding'));
      });

      test('should handle minimal JSON', () {
        final json = {
          'id': 'test.binding',
          'commandId': 'test.command',
          'keyCombination': 'Ctrl+S',
        };
        
        final binding = KeyBinding.fromJson(json);
        
        expect(binding.id, equals('test.binding'));
        expect(binding.commandId, equals('test.command'));
        expect(binding.keyCombination.key, equals(LogicalKeyboardKey.keyS));
        expect(binding.when, isNull);
        expect(binding.parameters, isEmpty);
        expect(binding.source, equals(BindingSource.default_));
        expect(binding.priority, equals(BindingPriority.normal));
        expect(binding.description, isNull);
      });
    });

    group('equality and hashCode', () {
      test('should be equal for same binding', () {
        final binding1 = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        final binding2 = KeyBinding(
          id: 'test.binding',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        expect(binding1, equals(binding2));
        expect(binding1.hashCode, equals(binding2.hashCode));
      });

      test('should not be equal for different ids', () {
        final binding1 = KeyBinding(
          id: 'test.binding1',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        final binding2 = KeyBinding(
          id: 'test.binding2',
          commandId: 'test.command',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );
        
        expect(binding1, isNot(equals(binding2)));
      });
    });
  });

  group('KeyContext', () {
    test('should create with values', () {
      final context = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
        'readOnly': false,
      });
      
      expect(context.getBool('editorFocus'), isTrue);
      expect(context.getBool('terminalFocus'), isFalse);
      expect(context.getBool('readOnly'), isFalse);
      expect(context.getBool('unknown'), isFalse);
    });

    test('should update values', () {
      final context = KeyContext({
        'editorFocus': true,
      });
      
      expect(context.getBool('editorFocus'), isTrue);
      
      context.set('editorFocus', false);
      expect(context.getBool('editorFocus'), isFalse);
      
      context.set('newValue', true);
      expect(context.getBool('newValue'), isTrue);
    });

    test('should merge contexts', () {
      final context1 = KeyContext({
        'editorFocus': true,
        'readOnly': false,
      });
      
      final context2 = KeyContext({
        'terminalFocus': true,
        'readOnly': true,
      });
      
      context1.merge(context2);
      final merged = context1;
      
      expect(merged.getBool('editorFocus'), isTrue);
      expect(merged.getBool('terminalFocus'), isTrue);
      expect(merged.getBool('readOnly'), isTrue); // context2 overrides
    });

    test('should clear context', () {
      final context = KeyContext({
        'editorFocus': true,
        'terminalFocus': false,
      });
      
      expect(context.getBool('editorFocus'), isTrue);
      
      context.clear();
      
      expect(context.getBool('editorFocus'), isFalse);
      expect(context.getBool('terminalFocus'), isFalse);
    });
  });

  group('BindingSource enum', () {
    test('should have correct values', () {
      expect(BindingSource.values, contains(BindingSource.default_));
      expect(BindingSource.values, contains(BindingSource.user));
      expect(BindingSource.values, contains(BindingSource.extension));
      expect(BindingSource.values, contains(BindingSource.system));
    });

    test('should convert to/from string', () {
      expect(BindingSource.fromString('default'), equals(BindingSource.default_));
      expect(BindingSource.fromString('user'), equals(BindingSource.user));
      expect(BindingSource.fromString('extension'), equals(BindingSource.extension));
      expect(BindingSource.fromString('system'), equals(BindingSource.system));
      expect(BindingSource.fromString('invalid'), equals(BindingSource.default_));
      
      expect(BindingSource.default_.toString(), contains('default'));
      expect(BindingSource.user.toString(), contains('user'));
      expect(BindingSource.extension.toString(), contains('extension'));
      expect(BindingSource.system.toString(), contains('system'));
    });
  });

  group('BindingPriority enum', () {
    test('should have correct values', () {
      expect(BindingPriority.values, contains(BindingPriority.low));
      expect(BindingPriority.values, contains(BindingPriority.normal));
      expect(BindingPriority.values, contains(BindingPriority.high));
      expect(BindingPriority.values, contains(BindingPriority.critical));
    });

    test('should convert to/from string', () {
      expect(BindingPriority.fromString('low'), equals(BindingPriority.low));
      expect(BindingPriority.fromString('normal'), equals(BindingPriority.normal));
      expect(BindingPriority.fromString('high'), equals(BindingPriority.high));
      expect(BindingPriority.fromString('critical'), equals(BindingPriority.critical));
      expect(BindingPriority.fromString('invalid'), equals(BindingPriority.normal));
      
      expect(BindingPriority.low.toString(), contains('low'));
      expect(BindingPriority.normal.toString(), contains('normal'));
      expect(BindingPriority.high.toString(), contains('high'));
      expect(BindingPriority.critical.toString(), contains('critical'));
    });

    test('should have correct priority values', () {
      expect(BindingPriority.low.value, equals(0));
      expect(BindingPriority.normal.value, equals(1));
      expect(BindingPriority.high.value, equals(2));
      expect(BindingPriority.critical.value, equals(3));
      
      expect(BindingPriority.critical.value, greaterThan(BindingPriority.high.value));
      expect(BindingPriority.high.value, greaterThan(BindingPriority.normal.value));
      expect(BindingPriority.normal.value, greaterThan(BindingPriority.low.value));
    });
  });
}