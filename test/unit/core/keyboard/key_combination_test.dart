import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';

void main() {
  group('KeyCombination', () {
    group('creation and properties', () {
      test('should create key combination with single key', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyA,
        );
        
        expect(combo.key, equals(LogicalKeyboardKey.keyA));
        expect(combo.ctrl, isFalse);
        expect(combo.alt, isFalse);
        expect(combo.shift, isFalse);
        expect(combo.meta, isFalse);
      });

      test('should create key combination with modifiers', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
          shift: true,
        );
        
        expect(combo.key, equals(LogicalKeyboardKey.keyS));
        expect(combo.ctrl, isTrue);
        expect(combo.shift, isTrue);
        expect(combo.alt, isFalse);
        expect(combo.meta, isFalse);
      });

      test('should create key combination with all modifiers', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyA,
          ctrl: true,
          alt: true,
          shift: true,
          meta: true,
        );
        
        expect(combo.key, equals(LogicalKeyboardKey.keyA));
        expect(combo.ctrl, isTrue);
        expect(combo.alt, isTrue);
        expect(combo.shift, isTrue);
        expect(combo.meta, isTrue);
      });
    });

    group('toKey string representation', () {
      test('should format single key', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyA,
        );
        
        expect(combo.toKey(), equals('A'));
      });

      test('should format key with single modifier', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        expect(combo.toKey(), equals('Ctrl+S'));
      });

      test('should format key with multiple modifiers in order', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
          alt: true,
          shift: true,
        );
        
        expect(combo.toKey(), equals('Ctrl+Alt+Shift+S'));
      });

      test('should use platform-specific meta key name', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          meta: true,
        );
        
        // This will vary by platform
        expect(
          combo.toKey(),
          anyOf(equals('Cmd+S'), equals('Meta+S')),
        );
      });
    });

    group('parse static method', () {
      test('should parse single key', () {
        final combo = KeyCombination.parse('A');
        
        expect(combo, isNotNull);
        expect(combo!.key, equals(LogicalKeyboardKey.keyA));
        expect(combo.ctrl, isFalse);
        expect(combo.alt, isFalse);
        expect(combo.shift, isFalse);
        expect(combo.meta, isFalse);
      });

      test('should parse key with modifier', () {
        final combo = KeyCombination.parse('Ctrl+S');
        
        expect(combo, isNotNull);
        expect(combo!.key, equals(LogicalKeyboardKey.keyS));
        expect(combo.ctrl, isTrue);
        expect(combo.alt, isFalse);
      });

      test('should parse key with multiple modifiers', () {
        final combo = KeyCombination.parse('Ctrl+Alt+Shift+F');
        
        expect(combo, isNotNull);
        expect(combo!.key, equals(LogicalKeyboardKey.keyF));
        expect(combo.ctrl, isTrue);
        expect(combo.alt, isTrue);
        expect(combo.shift, isTrue);
        expect(combo.meta, isFalse);
      });

      test('should parse platform-specific modifiers', () {
        final combo = KeyCombination.parse('Cmd+S');
        
        expect(combo, isNotNull);
        expect(combo!.meta, isTrue);
      });

      test('should handle case-insensitive modifiers', () {
        final combo = KeyCombination.parse('ctrl+shift+s');
        
        expect(combo, isNotNull);
        expect(combo!.ctrl, isTrue);
        expect(combo.shift, isTrue);
        expect(combo.key, equals(LogicalKeyboardKey.keyS));
      });

      test('should return null for invalid input', () {
        expect(KeyCombination.parse(''), isNull);
        expect(KeyCombination.parse('InvalidKey'), isNull);
        expect(KeyCombination.parse('Ctrl+'), isNull);
      });

      test('should parse special keys', () {
        var combo = KeyCombination.parse('Enter');
        expect(combo?.key, equals(LogicalKeyboardKey.enter));
        
        combo = KeyCombination.parse('Tab');
        expect(combo?.key, equals(LogicalKeyboardKey.tab));
        
        combo = KeyCombination.parse('Escape');
        expect(combo?.key, equals(LogicalKeyboardKey.escape));
        
        combo = KeyCombination.parse('Space');
        expect(combo?.key, equals(LogicalKeyboardKey.space));
        
        combo = KeyCombination.parse('Backspace');
        expect(combo?.key, equals(LogicalKeyboardKey.backspace));
        
        combo = KeyCombination.parse('Delete');
        expect(combo?.key, equals(LogicalKeyboardKey.delete));
      });

      test('should parse function keys', () {
        var combo = KeyCombination.parse('F1');
        expect(combo?.key, equals(LogicalKeyboardKey.f1));
        
        combo = KeyCombination.parse('F12');
        expect(combo?.key, equals(LogicalKeyboardKey.f12));
      });

      test('should parse arrow keys', () {
        var combo = KeyCombination.parse('ArrowUp');
        expect(combo?.key, equals(LogicalKeyboardKey.arrowUp));
        
        combo = KeyCombination.parse('ArrowDown');
        expect(combo?.key, equals(LogicalKeyboardKey.arrowDown));
        
        combo = KeyCombination.parse('ArrowLeft');
        expect(combo?.key, equals(LogicalKeyboardKey.arrowLeft));
        
        combo = KeyCombination.parse('ArrowRight');
        expect(combo?.key, equals(LogicalKeyboardKey.arrowRight));
      });
    });

    group('equality and hashCode', () {
      test('should be equal for same combination', () {
        final combo1 = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        final combo2 = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        expect(combo1, equals(combo2));
        expect(combo1.hashCode, equals(combo2.hashCode));
      });

      test('should not be equal for different keys', () {
        final combo1 = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        final combo2 = KeyCombination(
          key: LogicalKeyboardKey.keyA,
          ctrl: true,
        );
        
        expect(combo1, isNot(equals(combo2)));
      });

      test('should not be equal for different modifiers', () {
        final combo1 = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        final combo2 = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          alt: true,
        );
        
        expect(combo1, isNot(equals(combo2)));
      });
    });

    group('isSequenceStart', () {
      test('should identify sequence start combinations', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyK,
          ctrl: true,
        );
        
        expect(combo.isSequenceStart, isTrue);
      });

      test('should identify non-sequence combinations', () {
        final combo = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        expect(combo.isSequenceStart, isFalse);
      });
    });

    group('copyWith', () {
      test('should copy with modified properties', () {
        final original = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
        );
        
        final modified = original.copyWith(shift: true);
        
        expect(modified.key, equals(LogicalKeyboardKey.keyS));
        expect(modified.ctrl, isTrue);
        expect(modified.shift, isTrue);
        expect(modified.alt, isFalse);
      });

      test('should preserve original when no changes', () {
        final original = KeyCombination(
          key: LogicalKeyboardKey.keyS,
          ctrl: true,
          shift: true,
        );
        
        final copy = original.copyWith();
        
        expect(copy.key, equals(original.key));
        expect(copy.ctrl, equals(original.ctrl));
        expect(copy.shift, equals(original.shift));
        expect(copy.alt, equals(original.alt));
        expect(copy.meta, equals(original.meta));
      });
    });
  });
}