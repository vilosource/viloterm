import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';

void main() {
  group('KeyCombination Creation', () {
    test('should create key combination with modifiers', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
        alt: false,
        shift: false,
        meta: false,
      );
      
      expect(combo.key, equals(LogicalKeyboardKey.keyS));
      expect(combo.ctrl, isTrue);
      expect(combo.alt, isFalse);
      expect(combo.shift, isFalse);
      expect(combo.meta, isFalse);
    });
    
    test('should create key combination with all modifiers', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyF,
        ctrl: true,
        alt: true,
        shift: true,
        meta: true,
      );
      
      expect(combo.ctrl, isTrue);
      expect(combo.alt, isTrue);
      expect(combo.shift, isTrue);
      expect(combo.meta, isTrue);
    });
    
    test('should create key combination without modifiers', () {
      final combo = KeyCombination(key: LogicalKeyboardKey.escape);
      
      expect(combo.key, equals(LogicalKeyboardKey.escape));
      expect(combo.ctrl, isFalse);
      expect(combo.alt, isFalse);
      expect(combo.shift, isFalse);
      expect(combo.meta, isFalse);
    });
  });

  group('KeyCombination fromEvent', () {
    test('should create from raw key event with Ctrl', () {
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyS,
        isControlPressed: true,
      );
      
      final combo = KeyCombination.fromEvent(event);
      
      expect(combo.key, equals(LogicalKeyboardKey.keyS));
      expect(combo.ctrl, isTrue);
      expect(combo.alt, isFalse);
      expect(combo.shift, isFalse);
      expect(combo.meta, isFalse);
    });
    
    test('should create from raw key event with multiple modifiers', () {
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.keyF,
        isControlPressed: true,
        isAltPressed: true,
        isShiftPressed: true,
        isMetaPressed: true,
      );
      
      final combo = KeyCombination.fromEvent(event);
      
      expect(combo.key, equals(LogicalKeyboardKey.keyF));
      expect(combo.ctrl, isTrue);
      expect(combo.alt, isTrue);
      expect(combo.shift, isTrue);
      expect(combo.meta, isTrue);
    });
    
    test('should create from raw key event without modifiers', () {
      final event = MockRawKeyDownEvent(
        logicalKey: LogicalKeyboardKey.escape,
      );
      
      final combo = KeyCombination.fromEvent(event);
      
      expect(combo.key, equals(LogicalKeyboardKey.escape));
      expect(combo.ctrl, isFalse);
      expect(combo.alt, isFalse);
      expect(combo.shift, isFalse);
      expect(combo.meta, isFalse);
    });
  });

  group('KeyCombination Parsing', () {
    test('should parse simple key combination', () {
      final combo = KeyCombination.parse('Ctrl+S');
      
      expect(combo, isNotNull);
      expect(combo!.ctrl, isTrue);
      expect(combo.alt, isFalse);
      expect(combo.shift, isFalse);
      expect(combo.meta, isFalse);
      expect(combo.key, equals(LogicalKeyboardKey.keyS));
    });
    
    test('should parse multiple modifiers', () {
      final combo = KeyCombination.parse('Ctrl+Shift+Alt+F');
      
      expect(combo, isNotNull);
      expect(combo!.ctrl, isTrue);
      expect(combo.shift, isTrue);
      expect(combo.alt, isTrue);
      expect(combo.meta, isFalse);
      expect(combo.key, equals(LogicalKeyboardKey.keyF));
    });
    
    test('should parse case-insensitive modifiers', () {
      final combo = KeyCombination.parse('ctrl+shift+s');
      
      expect(combo, isNotNull);
      expect(combo!.ctrl, isTrue);
      expect(combo.shift, isTrue);
      expect(combo.key, equals(LogicalKeyboardKey.keyS));
    });
    
    test('should handle platform-specific modifiers', () {
      final macCombo = KeyCombination.parse('Cmd+S');
      final winCombo = KeyCombination.parse('Ctrl+S');
      
      expect(macCombo, isNotNull);
      expect(macCombo!.meta, isTrue);
      expect(macCombo.ctrl, isFalse);
      
      expect(winCombo, isNotNull);
      expect(winCombo!.ctrl, isTrue);
      expect(winCombo.meta, isFalse);
    });
    
    test('should parse function keys', () {
      final combo = KeyCombination.parse('F5');
      
      expect(combo, isNotNull);
      expect(combo!.key, equals(LogicalKeyboardKey.f5));
      expect(combo.ctrl, isFalse);
    });
    
    test('should parse special keys', () {
      final escapeCombo = KeyCombination.parse('Escape');
      expect(escapeCombo?.key, equals(LogicalKeyboardKey.escape));
      
      final enterCombo = KeyCombination.parse('Enter');
      expect(enterCombo?.key, equals(LogicalKeyboardKey.enter));
      
      final tabCombo = KeyCombination.parse('Tab');
      expect(tabCombo?.key, equals(LogicalKeyboardKey.tab));
      
      final spaceCombo = KeyCombination.parse('Space');
      expect(spaceCombo?.key, equals(LogicalKeyboardKey.space));
    });
    
    test('should parse arrow keys', () {
      final upCombo = KeyCombination.parse('ArrowUp');
      expect(upCombo?.key, equals(LogicalKeyboardKey.arrowUp));
      
      final downCombo = KeyCombination.parse('ArrowDown');
      expect(downCombo?.key, equals(LogicalKeyboardKey.arrowDown));
      
      final leftCombo = KeyCombination.parse('ArrowLeft');
      expect(leftCombo?.key, equals(LogicalKeyboardKey.arrowLeft));
      
      final rightCombo = KeyCombination.parse('ArrowRight');
      expect(rightCombo?.key, equals(LogicalKeyboardKey.arrowRight));
    });
    
    test('should return null for invalid input', () {
      expect(KeyCombination.parse(''), isNull);
      expect(KeyCombination.parse('InvalidKey'), isNull);
      expect(KeyCombination.parse('Ctrl+'), isNull);
      expect(KeyCombination.parse('+S'), isNull);
    });
    
    test('should handle modifier aliases', () {
      final controlCombo = KeyCombination.parse('Control+S');
      expect(controlCombo?.ctrl, isTrue);
      
      final commandCombo = KeyCombination.parse('Command+S');
      expect(commandCombo?.meta, isTrue);
    });
  });

  group('KeyCombination String Representation', () {
    test('should generate correct string for single modifier', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      );
      
      expect(combo.toKey(), equals('Ctrl+S'));
    });
    
    test('should generate correct string for multiple modifiers', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyF,
        ctrl: true,
        alt: true,
        shift: true,
      );
      
      final key = combo.toKey();
      expect(key, contains('Ctrl'));
      expect(key, contains('Alt'));
      expect(key, contains('Shift'));
      expect(key, contains('F'));
      expect(key, endsWith('F')); // Key should be last
    });
    
    test('should generate correct string without modifiers', () {
      final combo = KeyCombination(key: LogicalKeyboardKey.escape);
      
      expect(combo.toKey(), equals('Escape'));
    });
    
    test('should handle platform-specific meta key display', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        meta: true,
      );
      
      final key = combo.toKey();
      if (Platform.isMacOS) {
        expect(key, equals('Cmd+S'));
      } else {
        expect(key, equals('Meta+S'));
      }
    });
    
    test('should maintain consistent modifier order', () {
      final combo = KeyCombination(
        key: LogicalKeyboardKey.keyT,
        shift: true,
        alt: true,
        ctrl: true,
        meta: true,
      );
      
      final key = combo.toKey();
      final parts = key.split('+');
      
      // Should maintain consistent order: Ctrl, Alt, Shift, Meta/Cmd, Key
      expect(parts.indexOf('Ctrl'), lessThan(parts.indexOf('Alt')));
      expect(parts.indexOf('Alt'), lessThan(parts.indexOf('Shift')));
      expect(parts.last, equals('T')); // Key should be last
    });
  });

  group('KeyCombination Equality', () {
    test('should be equal for same key and modifiers', () {
      final combo1 = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
        alt: false,
      );
      
      final combo2 = KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
        alt: false,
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

  group('KeyCombination Validation', () {
    test('should validate modifier-only combinations', () {
      expect(
        () => KeyCombination(
          key: LogicalKeyboardKey.controlLeft,
          ctrl: true,
        ),
        throwsA(isA<InvalidKeyBindingException>()),
      );
    });
    
    test('should require at least a key', () {
      expect(
        () => KeyCombination(key: LogicalKeyboardKey(0x00000000)),
        throwsA(isA<InvalidKeyBindingException>()),
      );
    });
    
    test('should accept valid key combinations', () {
      expect(
        () => KeyCombination(
          key: LogicalKeyboardKey.keyA,
          ctrl: true,
        ),
        returnsNormally,
      );
      
      expect(
        () => KeyCombination(key: LogicalKeyboardKey.f1),
        returnsNormally,
      );
      
      expect(
        () => KeyCombination(key: LogicalKeyboardKey.escape),
        returnsNormally,
      );
    });
  });
}

// Mock event class for testing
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

// Exception class that should be defined in the implementation
class InvalidKeyBindingException implements Exception {
  final String message;
  InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}