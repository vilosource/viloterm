import 'dart:io';
import 'package:flutter/services.dart';

/// Represents a keyboard key combination with modifiers
class KeyCombination {
  final LogicalKeyboardKey key;
  final bool ctrl;
  final bool alt;
  final bool shift;
  final bool meta;

  const KeyCombination({
    required this.key,
    this.ctrl = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  /// Creates a KeyCombination from a RawKeyEvent
  factory KeyCombination.fromEvent(RawKeyEvent event) {
    return KeyCombination(
      key: event.logicalKey,
      ctrl: event.data.isModifierPressed(ModifierKey.controlModifier),
      alt: event.data.isModifierPressed(ModifierKey.altModifier),
      shift: event.data.isModifierPressed(ModifierKey.shiftModifier),
      meta: event.data.isModifierPressed(ModifierKey.metaModifier),
    );
  }

  /// Returns a string representation of the key combination
  String toKey() {
    final parts = <String>[];
    
    if (ctrl) parts.add('Ctrl');
    if (alt) parts.add('Alt');
    if (shift) parts.add('Shift');
    if (meta) parts.add(Platform.isMacOS ? 'Cmd' : 'Meta');
    
    parts.add(_keyToString(key));
    
    return parts.join('+');
  }

  /// Parses a string representation into a KeyCombination
  static KeyCombination? parse(String shortcut) {
    if (shortcut.isEmpty) return null;
    
    final parts = shortcut.split('+').map((s) => s.trim()).toList();
    if (parts.isEmpty) return null;
    
    var ctrl = false;
    var alt = false;
    var shift = false;
    var meta = false;
    
    // Process modifiers (all parts except the last)
    for (var i = 0; i < parts.length - 1; i++) {
      final part = parts[i].toLowerCase();
      switch (part) {
        case 'ctrl':
        case 'control':
          ctrl = true;
          break;
        case 'alt':
          alt = true;
          break;
        case 'shift':
          shift = true;
          break;
        case 'cmd':
        case 'command':
        case 'meta':
        case 'win':
        case 'windows':
          meta = true;
          break;
      }
    }
    
    // Process the key (last part)
    final keyStr = parts.last;
    final key = _stringToKey(keyStr);
    if (key == null) return null;
    
    return KeyCombination(
      key: key,
      ctrl: ctrl,
      alt: alt,
      shift: shift,
      meta: meta,
    );
  }

  /// Checks if this combination matches a RawKeyEvent
  bool matches(RawKeyEvent event) {
    if (event.logicalKey != key) return false;
    if (event.isControlPressed != ctrl) return false;
    if (event.isAltPressed != alt) return false;
    if (event.isShiftPressed != shift) return false;
    if (event.isMetaPressed != meta) return false;
    return true;
  }

  /// Returns true if this combination typically starts a key sequence
  bool get isSequenceStart {
    // Common sequence starters like Ctrl+K
    return ctrl && key == LogicalKeyboardKey.keyK;
  }

  /// Creates a copy with modified properties
  KeyCombination copyWith({
    LogicalKeyboardKey? key,
    bool? ctrl,
    bool? alt,
    bool? shift,
    bool? meta,
  }) {
    return KeyCombination(
      key: key ?? this.key,
      ctrl: ctrl ?? this.ctrl,
      alt: alt ?? this.alt,
      shift: shift ?? this.shift,
      meta: meta ?? this.meta,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is KeyCombination &&
        other.key == key &&
        other.ctrl == ctrl &&
        other.alt == alt &&
        other.shift == shift &&
        other.meta == meta;
  }

  @override
  int get hashCode {
    return Object.hash(key, ctrl, alt, shift, meta);
  }

  @override
  String toString() => toKey();

  /// Converts a LogicalKeyboardKey to a string representation
  static String _keyToString(LogicalKeyboardKey key) {
    // Handle letter keys
    if (key.keyId >= LogicalKeyboardKey.keyA.keyId &&
        key.keyId <= LogicalKeyboardKey.keyZ.keyId) {
      final charCode = key.keyId - LogicalKeyboardKey.keyA.keyId + 65; // 'A'
      return String.fromCharCode(charCode);
    }
    
    // Handle number keys
    if (key.keyId >= LogicalKeyboardKey.digit0.keyId &&
        key.keyId <= LogicalKeyboardKey.digit9.keyId) {
      final digit = key.keyId - LogicalKeyboardKey.digit0.keyId;
      return digit.toString();
    }
    
    // Handle special keys
    final specialKeys = {
      LogicalKeyboardKey.enter: 'Enter',
      LogicalKeyboardKey.tab: 'Tab',
      LogicalKeyboardKey.escape: 'Escape',
      LogicalKeyboardKey.space: 'Space',
      LogicalKeyboardKey.backspace: 'Backspace',
      LogicalKeyboardKey.delete: 'Delete',
      LogicalKeyboardKey.arrowUp: 'ArrowUp',
      LogicalKeyboardKey.arrowDown: 'ArrowDown',
      LogicalKeyboardKey.arrowLeft: 'ArrowLeft',
      LogicalKeyboardKey.arrowRight: 'ArrowRight',
      LogicalKeyboardKey.home: 'Home',
      LogicalKeyboardKey.end: 'End',
      LogicalKeyboardKey.pageUp: 'PageUp',
      LogicalKeyboardKey.pageDown: 'PageDown',
      LogicalKeyboardKey.insert: 'Insert',
    };
    
    if (specialKeys.containsKey(key)) {
      return specialKeys[key]!;
    }
    
    // Handle function keys
    if (key.keyId >= LogicalKeyboardKey.f1.keyId &&
        key.keyId <= LogicalKeyboardKey.f24.keyId) {
      final fNum = key.keyId - LogicalKeyboardKey.f1.keyId + 1;
      return 'F$fNum';
    }
    
    // Default to key label
    return key.keyLabel.toUpperCase();
  }

  /// Converts a string to a LogicalKeyboardKey
  static LogicalKeyboardKey? _stringToKey(String str) {
    final upperStr = str.toUpperCase();
    
    // Handle single letters
    if (upperStr.length == 1) {
      final charCode = upperStr.codeUnitAt(0);
      if (charCode >= 65 && charCode <= 90) { // A-Z
        final keyId = LogicalKeyboardKey.keyA.keyId + (charCode - 65);
        return LogicalKeyboardKey.findKeyByKeyId(keyId);
      }
      if (charCode >= 48 && charCode <= 57) { // 0-9
        final keyId = LogicalKeyboardKey.digit0.keyId + (charCode - 48);
        return LogicalKeyboardKey.findKeyByKeyId(keyId);
      }
    }
    
    // Handle special key names
    final specialKeyMap = {
      'ENTER': LogicalKeyboardKey.enter,
      'TAB': LogicalKeyboardKey.tab,
      'ESCAPE': LogicalKeyboardKey.escape,
      'ESC': LogicalKeyboardKey.escape,
      'SPACE': LogicalKeyboardKey.space,
      'BACKSPACE': LogicalKeyboardKey.backspace,
      'DELETE': LogicalKeyboardKey.delete,
      'DEL': LogicalKeyboardKey.delete,
      'ARROWUP': LogicalKeyboardKey.arrowUp,
      'UP': LogicalKeyboardKey.arrowUp,
      'ARROWDOWN': LogicalKeyboardKey.arrowDown,
      'DOWN': LogicalKeyboardKey.arrowDown,
      'ARROWLEFT': LogicalKeyboardKey.arrowLeft,
      'LEFT': LogicalKeyboardKey.arrowLeft,
      'ARROWRIGHT': LogicalKeyboardKey.arrowRight,
      'RIGHT': LogicalKeyboardKey.arrowRight,
      'HOME': LogicalKeyboardKey.home,
      'END': LogicalKeyboardKey.end,
      'PAGEUP': LogicalKeyboardKey.pageUp,
      'PAGEDOWN': LogicalKeyboardKey.pageDown,
      'INSERT': LogicalKeyboardKey.insert,
      'INS': LogicalKeyboardKey.insert,
    };
    
    if (specialKeyMap.containsKey(upperStr)) {
      return specialKeyMap[upperStr];
    }
    
    // Handle function keys
    if (upperStr.startsWith('F') && upperStr.length <= 3) {
      final numStr = upperStr.substring(1);
      final num = int.tryParse(numStr);
      if (num != null && num >= 1 && num <= 24) {
        final keyId = LogicalKeyboardKey.f1.keyId + (num - 1);
        return LogicalKeyboardKey.findKeyByKeyId(keyId);
      }
    }
    
    return null;
  }
}