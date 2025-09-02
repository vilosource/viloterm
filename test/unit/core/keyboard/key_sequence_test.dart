import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/keyboard/key_sequence.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';

void main() {
  group('KeySequence Creation', () {
    test('should create key sequence with single combination', () {
      final combination = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      );
      
      final sequence = KeySequence([combination]);
      
      expect(sequence.combinations, hasLength(1));
      expect(sequence.combinations.first, equals(combination));
    });
    
    test('should create key sequence with multiple combinations', () {
      final combo1 = KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true);
      final combo2 = KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true);
      final combo3 = KeyCombination(key: LogicalKeyboardKey.keyD, alt: true);
      
      final sequence = KeySequence([combo1, combo2, combo3]);
      
      expect(sequence.combinations, hasLength(3));
      expect(sequence.combinations[0], equals(combo1));
      expect(sequence.combinations[1], equals(combo2));
      expect(sequence.combinations[2], equals(combo3));
    });
    
    test('should not allow empty sequence', () {
      expect(
        () => KeySequence([]),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('KeySequence Parsing', () {
    test('should parse single key sequence', () {
      final sequence = KeySequence.parse('Ctrl+S');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(1));
      expect(sequence.combinations.first.ctrl, isTrue);
      expect(sequence.combinations.first.key, equals(LogicalKeyboardKey.keyS));
    });
    
    test('should parse two-key sequence', () {
      final sequence = KeySequence.parse('Ctrl+K, Ctrl+C');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(2));
      
      final first = sequence.combinations[0];
      expect(first.ctrl, isTrue);
      expect(first.key, equals(LogicalKeyboardKey.keyK));
      
      final second = sequence.combinations[1];
      expect(second.ctrl, isTrue);
      expect(second.key, equals(LogicalKeyboardKey.keyC));
    });
    
    test('should parse multi-key sequence', () {
      final sequence = KeySequence.parse('Ctrl+K, Ctrl+C, Alt+F');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(3));
      
      expect(sequence.combinations[0].ctrl, isTrue);
      expect(sequence.combinations[0].key, equals(LogicalKeyboardKey.keyK));
      
      expect(sequence.combinations[1].ctrl, isTrue);
      expect(sequence.combinations[1].key, equals(LogicalKeyboardKey.keyC));
      
      expect(sequence.combinations[2].alt, isTrue);
      expect(sequence.combinations[2].key, equals(LogicalKeyboardKey.keyF));
    });
    
    test('should handle whitespace in sequence parsing', () {
      final sequence1 = KeySequence.parse('Ctrl+K,Ctrl+C'); // No spaces
      final sequence2 = KeySequence.parse('Ctrl+K, Ctrl+C'); // Spaces after comma
      final sequence3 = KeySequence.parse('Ctrl+K , Ctrl+C'); // Spaces around comma
      
      expect(sequence1, isNotNull);
      expect(sequence2, isNotNull);
      expect(sequence3, isNotNull);
      
      expect(sequence1!.combinations, hasLength(2));
      expect(sequence2!.combinations, hasLength(2));
      expect(sequence3!.combinations, hasLength(2));
    });
    
    test('should parse complex sequences with different modifiers', () {
      final sequence = KeySequence.parse('Ctrl+Shift+P, Alt+F4, Meta+Enter');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(3));
      
      final first = sequence.combinations[0];
      expect(first.ctrl, isTrue);
      expect(first.shift, isTrue);
      expect(first.key, equals(LogicalKeyboardKey.keyP));
      
      final second = sequence.combinations[1];
      expect(second.alt, isTrue);
      expect(second.key, equals(LogicalKeyboardKey.f4));
      
      final third = sequence.combinations[2];
      expect(third.meta, isTrue);
      expect(third.key, equals(LogicalKeyboardKey.enter));
    });
    
    test('should return null for invalid sequences', () {
      expect(KeySequence.parse(''), isNull);
      expect(KeySequence.parse('InvalidKey'), isNull);
      expect(KeySequence.parse('Ctrl+K, InvalidKey'), isNull);
      expect(KeySequence.parse('Ctrl+, Ctrl+C'), isNull); // Invalid first part
      expect(KeySequence.parse('Ctrl+K,'), isNull); // Trailing comma
    });
    
    test('should handle function keys in sequences', () {
      final sequence = KeySequence.parse('F1, F2, F12');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(3));
      expect(sequence.combinations[0].key, equals(LogicalKeyboardKey.f1));
      expect(sequence.combinations[1].key, equals(LogicalKeyboardKey.f2));
      expect(sequence.combinations[2].key, equals(LogicalKeyboardKey.f12));
    });
    
    test('should handle special keys in sequences', () {
      final sequence = KeySequence.parse('Escape, Enter, Tab');
      
      expect(sequence, isNotNull);
      expect(sequence!.combinations, hasLength(3));
      expect(sequence.combinations[0].key, equals(LogicalKeyboardKey.escape));
      expect(sequence.combinations[1].key, equals(LogicalKeyboardKey.enter));
      expect(sequence.combinations[2].key, equals(LogicalKeyboardKey.tab));
    });
  });

  group('KeySequence String Representation', () {
    test('should generate string for single combination', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyS, ctrl: true),
      ]);
      
      expect(sequence.toKey(), equals('Ctrl+S'));
    });
    
    test('should generate string for two combinations', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      expect(sequence.toKey(), equals('Ctrl+K, Ctrl+C'));
    });
    
    test('should generate string for multiple combinations', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, alt: true),
      ]);
      
      expect(sequence.toKey(), equals('Ctrl+K, Ctrl+C, Alt+D'));
    });
    
    test('should generate string with consistent formatting', () {
      final sequence = KeySequence([
        KeyCombination(
          key: LogicalKeyboardKey.keyF,
          ctrl: true,
          alt: true,
          shift: true,
        ),
        KeyCombination(key: LogicalKeyboardKey.escape),
      ]);
      
      final key = sequence.toKey();
      expect(key, contains('Ctrl+Alt+Shift+F'));
      expect(key, contains('Escape'));
      expect(key, contains(', '));
    });
  });

  group('KeySequence Matching', () {
    test('should match exact sequence', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final matchingKeys = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ];
      
      expect(sequence.matches(matchingKeys), isTrue);
    });
    
    test('should not match partial sequence', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final partialKeys = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
      ];
      
      expect(sequence.matches(partialKeys), isFalse);
    });
    
    test('should not match wrong sequence', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final wrongKeys = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, ctrl: true), // Wrong second key
      ];
      
      expect(sequence.matches(wrongKeys), isFalse);
    });
    
    test('should not match longer sequence', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final longerKeys = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, ctrl: true), // Extra key
      ];
      
      expect(sequence.matches(longerKeys), isFalse);
    });
    
    test('should match single key sequence', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.f1),
      ]);
      
      final matchingKeys = [
        KeyCombination(key: LogicalKeyboardKey.f1),
      ];
      
      expect(sequence.matches(matchingKeys), isTrue);
    });
  });

  group('KeySequence Prefix Matching', () {
    test('should identify valid prefixes', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, alt: true),
      ]);
      
      final prefix1 = [KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true)];
      final prefix2 = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ];
      
      expect(sequence.isPrefix(prefix1), isTrue);
      expect(sequence.isPrefix(prefix2), isTrue);
    });
    
    test('should reject invalid prefixes', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final wrongPrefix = [KeyCombination(key: LogicalKeyboardKey.keyD, ctrl: true)];
      final longerThanSequence = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, ctrl: true),
      ];
      
      expect(sequence.isPrefix(wrongPrefix), isFalse);
      expect(sequence.isPrefix(longerThanSequence), isFalse);
    });
    
    test('should handle empty prefix', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
      ]);
      
      expect(sequence.isPrefix([]), isTrue); // Empty is always a prefix
    });
    
    test('should handle exact match as prefix', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final exactMatch = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ];
      
      expect(sequence.isPrefix(exactMatch), isTrue);
    });
  });

  group('KeySequence Equality', () {
    test('should be equal for same combinations', () {
      final sequence1 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final sequence2 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      expect(sequence1, equals(sequence2));
      expect(sequence1.hashCode, equals(sequence2.hashCode));
    });
    
    test('should not be equal for different combinations', () {
      final sequence1 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final sequence2 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, ctrl: true), // Different second key
      ]);
      
      expect(sequence1, isNot(equals(sequence2)));
    });
    
    test('should not be equal for different lengths', () {
      final sequence1 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
      ]);
      
      final sequence2 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      expect(sequence1, isNot(equals(sequence2)));
    });
    
    test('should not be equal for different order', () {
      final sequence1 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]);
      
      final sequence2 = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true), // Reversed order
      ]);
      
      expect(sequence1, isNot(equals(sequence2)));
    });
  });

  group('KeySequence Validation', () {
    test('should validate sequence length limits', () {
      // Test maximum sequence length
      final tooLongCombinations = List.generate(
        20,
        (i) => KeyCombination(key: LogicalKeyboardKey.digit0, ctrl: true),
      );
      
      expect(
        () => KeySequence(tooLongCombinations),
        throwsA(isA<ArgumentError>()),
      );
    });
    
    test('should validate individual combinations', () {
      expect(
        () => KeySequence([
          KeyCombination(key: LogicalKeyboardKey(0x00000000)), // Invalid key
        ]),
        throwsA(isA<InvalidKeyBindingException>()),
      );
    });
    
    test('should accept valid sequences', () {
      expect(
        () => KeySequence([
          KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
          KeyCombination(key: LogicalKeyboardKey.keyD, alt: true),
        ]),
        returnsNormally,
      );
    });
  });

  group('KeySequence Performance', () {
    test('should efficiently handle large sequences', () {
      final largeCombinations = List.generate(
        10, // Within reasonable limits
        (i) => KeyCombination(
          key: LogicalKeyboardKey.digit0,
          ctrl: i % 2 == 0,
          alt: i % 3 == 0,
        ),
      );
      
      final stopwatch = Stopwatch()..start();
      final sequence = KeySequence(largeCombinations);
      final key = sequence.toKey();
      stopwatch.stop();
      
      expect(sequence.combinations, hasLength(10));
      expect(key, isNotEmpty);
      expect(stopwatch.elapsedMilliseconds, lessThan(100)); // Should be fast
    });
    
    test('should efficiently match sequences', () {
      final sequence = KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, alt: true),
      ]);
      
      final testKeys = [
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyD, alt: true),
      ];
      
      final stopwatch = Stopwatch()..start();
      for (int i = 0; i < 1000; i++) {
        sequence.matches(testKeys);
      }
      stopwatch.stop();
      
      expect(stopwatch.elapsedMilliseconds, lessThan(100)); // Should be fast
    });
  });
}

// Exception class that should be defined in the implementation
class InvalidKeyBindingException implements Exception {
  final String message;
  InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}