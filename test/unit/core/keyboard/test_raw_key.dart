import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  test('Check RawKeyEvent properties', () {
    final event = RawKeyDownEvent(
      data: _MockRawKeyEventData(
        logicalKey: LogicalKeyboardKey.keyK,
        isControlPressed: true,
      ),
    );
    
    print('Event logical key: ${event.logicalKey}');
    print('Event isControlPressed: ${event.isControlPressed}');
    print('Data logical key: ${event.data.logicalKey}');
    print('Data isModifierPressed(ctrl): ${event.data.isModifierPressed(ModifierKey.controlModifier)}');
    
    expect(event.logicalKey, equals(LogicalKeyboardKey.keyK));
    expect(event.isControlPressed, isTrue);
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