import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/key_sequence.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';

void main() {
  group('KeySequence', () {
    group('creation', () {
      test('should create sequence with valid combinations', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        expect(sequence.combinations, hasLength(2));
        expect(sequence.combinations[0].key, equals(LogicalKeyboardKey.keyK));
        expect(sequence.combinations[1].key, equals(LogicalKeyboardKey.keyC));
      });

      test('should reject empty sequences', () {
        expect(
          () => KeySequence([]),
          throwsArgumentError,
        );
      });

      test('should reject sequences longer than 10 keys', () {
        final longSequence = List.generate(
          11,
          (i) => KeyCombination(key: LogicalKeyboardKey.keyA),
        );

        expect(
          () => KeySequence(longSequence),
          throwsArgumentError,
        );
      });
    });

    group('matching', () {
      test('should match exact sequence', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final input = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ];

        expect(sequence.matches(input), isTrue);
      });

      test('should not match partial sequence', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final input = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        ];

        expect(sequence.matches(input), isFalse);
      });

      test('should not match wrong sequence', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final input = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyX, ctrl: true),
        ];

        expect(sequence.matches(input), isFalse);
      });
    });

    group('prefix checking', () {
      test('should identify valid prefix', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyS, ctrl: true),
        ]);

        final prefix = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ];

        expect(sequence.isPrefix(prefix), isTrue);
      });

      test('should identify invalid prefix', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final notPrefix = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyX, ctrl: true),
        ];

        expect(sequence.isPrefix(notPrefix), isFalse);
      });

      test('should handle empty prefix', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        ]);

        expect(sequence.isPrefix([]), isTrue);
      });

      test('should handle longer than sequence as not prefix', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        ]);

        final longer = [
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ];

        expect(sequence.isPrefix(longer), isFalse);
      });
    });

    group('parsing', () {
      test('should parse sequence from string', () {
        final sequence = KeySequence.parse('Ctrl+K, Ctrl+C');

        expect(sequence, isNotNull);
        expect(sequence!.combinations, hasLength(2));
        expect(sequence.combinations[0].toKey(), equals('Ctrl+K'));
        expect(sequence.combinations[1].toKey(), equals('Ctrl+C'));
      });

      test('should parse sequence with spaces', () {
        final sequence = KeySequence.parse('Ctrl+K , Ctrl+C');

        expect(sequence, isNotNull);
        expect(sequence!.combinations, hasLength(2));
      });

      test('should return null for invalid sequence string', () {
        expect(KeySequence.parse(''), isNull);
        expect(KeySequence.parse('InvalidKey'), isNull);
        expect(KeySequence.parse('Ctrl+K, InvalidKey'), isNull);
      });
    });

    group('toString', () {
      test('should format sequence as string', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        expect(sequence.toString(), equals('Ctrl+K, Ctrl+C'));
      });

      test('should format single key sequence', () {
        final sequence = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyS, ctrl: true, shift: true),
        ]);

        expect(sequence.toString(), equals('Ctrl+Shift+S'));
      });
    });

    group('equality', () {
      test('should be equal for same combinations', () {
        final seq1 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final seq2 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        expect(seq1, equals(seq2));
        expect(seq1.hashCode, equals(seq2.hashCode));
      });

      test('should not be equal for different combinations', () {
        final seq1 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        final seq2 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyX, ctrl: true),
        ]);

        expect(seq1, isNot(equals(seq2)));
      });

      test('should not be equal for different lengths', () {
        final seq1 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        ]);

        final seq2 = KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]);

        expect(seq1, isNot(equals(seq2)));
      });
    });
  });

  group('KeySequenceBinding in KeyboardManager', () {
    late KeyboardManager manager;

    setUp(() {
      manager = KeyboardManager();
    });

    tearDown(() {
      manager.dispose();
    });

    test('should register key sequence', () {
      final binding = KeySequenceBinding(
        id: 'comment.line',
        commandId: 'editor.commentLine',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]),
      );

      manager.registerKeySequence(binding);

      // Sequence registration is internal, just verify no exceptions
      expect(() => manager.registerKeySequence(binding), returnsNormally);
    });

    test('should handle sequence with timeout', () async {
      final binding = KeySequenceBinding(
        id: 'test.timeout',
        commandId: 'test.command',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyT, ctrl: true),
        ]),
        timeoutMs: 500,
      );

      manager.registerKeySequence(binding);

      // Simulate first key
      final event1 = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyK,
          isControlPressed: true,
        ),
      );

      final handled1 = await manager.handleKeyEvent(event1);
      expect(handled1, isTrue);
      expect(manager.isSequenceActive, isTrue);

      // Wait for timeout
      await Future.delayed(const Duration(milliseconds: 600));

      // Sequence should have timed out
      expect(manager.isSequenceActive, isFalse);
    });

    test('should cancel sequence on wrong key', () async {
      final binding = KeySequenceBinding(
        id: 'test.sequence',
        commandId: 'test.command',
        sequence: KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        ]),
      );

      manager.registerKeySequence(binding);

      // Start sequence
      final event1 = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyK,
          isControlPressed: true,
        ),
      );

      await manager.handleKeyEvent(event1);
      expect(manager.isSequenceActive, isTrue);

      // Wrong key - should cancel
      final event2 = RawKeyDownEvent(
        data: _MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyX,
          isControlPressed: true,
        ),
      );

      final handled2 = await manager.handleKeyEvent(event2);
      expect(handled2, isFalse);
      expect(manager.isSequenceActive, isFalse);
    });
  });
}

// Mock implementation for testing
class _MockRawKeyEventData extends RawKeyEventData {
  @override
  final LogicalKeyboardKey logicalKey;
  
  @override
  final bool isControlPressed;
  
  @override
  final bool isAltPressed;
  
  @override
  final bool isShiftPressed;
  
  @override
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