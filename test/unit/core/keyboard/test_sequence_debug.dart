import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/key_sequence.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';

void main() {
  test('Debug sequence registration', () async {
    final manager = KeyboardManager();
    
    final binding = KeySequenceBinding(
      id: 'test.sequence',
      commandId: 'test.command',
      sequence: KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]),
    );
    
    print('Registering sequence: ${binding.id}');
    manager.registerKeySequence(binding);
    
    // Debug: Check if sequence is registered
    print('Sequences registered: ${manager.debugGetSequenceCount()}');
    
    // Create first key event
    final event1 = RawKeyDownEvent(
      data: _MockRawKeyEventData(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      ),
    );
    
    print('Handling first key event: Ctrl+K');
    final handled1 = await manager.handleKeyEvent(event1);
    print('First key handled: $handled1');
    print('Is sequence active: ${manager.isSequenceActive}');
    
    expect(handled1, isTrue);
    expect(manager.isSequenceActive, isTrue);
  });
}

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