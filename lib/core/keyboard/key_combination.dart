import 'dart:io';
import 'package:flutter/services.dart';

/// Represents a key combination (key + modifiers) for keyboard shortcuts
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

  /// Create a KeyCombination from a raw key event
  factory KeyCombination.fromEvent(RawKeyEvent event) {
    return KeyCombination(
      key: event.logicalKey,
      ctrl: event.isControlPressed,
      alt: event.isAltPressed,
      shift: event.isShiftPressed,
      meta: event.isMetaPressed,
    );
  }

  /// Parse a key combination from a string (e.g., "Ctrl+S", "Cmd+Shift+P")
  static KeyCombination? parse(String shortcut) {
    if (shortcut.trim().isEmpty) return null;

    final parts = shortcut.split('+').map((s) => s.trim()).toList();
    if (parts.isEmpty) return null;

    var ctrl = false;
    var alt = false;
    var shift = false;
    var meta = false;

    // Process modifiers (all parts except the last)
    for (final part in parts.sublist(0, parts.length - 1)) {
      switch (part.toLowerCase()) {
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
          meta = true;
          break;
        default:
          return null; // Invalid modifier
      }
    }

    // Process the key (last part)
    final keyStr = parts.last.toLowerCase();
    final key = _stringToKey(keyStr);
    if (key == null) return null;

    final combination = KeyCombination(
      key: key,
      ctrl: ctrl,
      alt: alt,
      shift: shift,
      meta: meta,
    );

    // Validate the combination
    if (!_isValidCombination(combination)) {
      throw InvalidKeyBindingException('Invalid key combination: $shortcut');
    }

    return combination;
  }

  /// Convert key combination to string representation
  String toKey() {
    final parts = <String>[];
    
    if (ctrl) parts.add('Ctrl');
    if (alt) parts.add('Alt');
    if (shift) parts.add('Shift');
    if (meta) {
      parts.add(Platform.isMacOS ? 'Cmd' : 'Meta');
    }
    
    parts.add(_keyToString(key));
    
    return parts.join('+');
  }

  /// Check if this combination matches a list of keys
  bool matches(List<KeyCombination> keys) {
    if (keys.length != 1) return false;
    return this == keys.first;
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
  int get hashCode => Object.hash(key, ctrl, alt, shift, meta);

  @override
  String toString() => toKey();

  /// Convert LogicalKeyboardKey to string
  static String _keyToString(LogicalKeyboardKey key) {
    // Handle letter keys
    if (key.keyId >= LogicalKeyboardKey.keyA.keyId && 
        key.keyId <= LogicalKeyboardKey.keyZ.keyId) {
      return String.fromCharCode(key.keyId - LogicalKeyboardKey.keyA.keyId + 65);
    }
    
    // Handle digit keys
    if (key.keyId >= LogicalKeyboardKey.digit0.keyId && 
        key.keyId <= LogicalKeyboardKey.digit9.keyId) {
      return String.fromCharCode(key.keyId - LogicalKeyboardKey.digit0.keyId + 48);
    }

    // Handle function keys
    if (key.keyId >= LogicalKeyboardKey.f1.keyId && 
        key.keyId <= LogicalKeyboardKey.f12.keyId) {
      return 'F${key.keyId - LogicalKeyboardKey.f1.keyId + 1}';
    }

    // Handle special keys
    switch (key) {
      case LogicalKeyboardKey.escape:
        return 'Escape';
      case LogicalKeyboardKey.enter:
        return 'Enter';
      case LogicalKeyboardKey.tab:
        return 'Tab';
      case LogicalKeyboardKey.space:
        return 'Space';
      case LogicalKeyboardKey.backspace:
        return 'Backspace';
      case LogicalKeyboardKey.delete:
        return 'Delete';
      case LogicalKeyboardKey.arrowUp:
        return 'ArrowUp';
      case LogicalKeyboardKey.arrowDown:
        return 'ArrowDown';
      case LogicalKeyboardKey.arrowLeft:
        return 'ArrowLeft';
      case LogicalKeyboardKey.arrowRight:
        return 'ArrowRight';
      case LogicalKeyboardKey.home:
        return 'Home';
      case LogicalKeyboardKey.end:
        return 'End';
      case LogicalKeyboardKey.pageUp:
        return 'PageUp';
      case LogicalKeyboardKey.pageDown:
        return 'PageDown';
      default:
        return key.keyLabel.isNotEmpty ? key.keyLabel : 'Unknown';
    }
  }

  /// Convert string to LogicalKeyboardKey
  static LogicalKeyboardKey? _stringToKey(String keyStr) {
    final lower = keyStr.toLowerCase();

    // Handle single letters
    if (lower.length == 1 && lower.codeUnitAt(0) >= 97 && lower.codeUnitAt(0) <= 122) {
      return LogicalKeyboardKey.findKeyByKeyId(
        LogicalKeyboardKey.keyA.keyId + lower.codeUnitAt(0) - 97
      );
    }

    // Handle digits
    if (lower.length == 1 && lower.codeUnitAt(0) >= 48 && lower.codeUnitAt(0) <= 57) {
      return LogicalKeyboardKey.findKeyByKeyId(
        LogicalKeyboardKey.digit0.keyId + lower.codeUnitAt(0) - 48
      );
    }

    // Handle function keys
    if (lower.startsWith('f') && lower.length <= 3) {
      final numStr = lower.substring(1);
      final num = int.tryParse(numStr);
      if (num != null && num >= 1 && num <= 12) {
        return LogicalKeyboardKey.findKeyByKeyId(
          LogicalKeyboardKey.f1.keyId + num - 1
        );
      }
    }

    // Handle special keys
    switch (lower) {
      case 'escape':
        return LogicalKeyboardKey.escape;
      case 'enter':
        return LogicalKeyboardKey.enter;
      case 'tab':
        return LogicalKeyboardKey.tab;
      case 'space':
        return LogicalKeyboardKey.space;
      case 'backspace':
        return LogicalKeyboardKey.backspace;
      case 'delete':
        return LogicalKeyboardKey.delete;
      case 'arrowup':
        return LogicalKeyboardKey.arrowUp;
      case 'arrowdown':
        return LogicalKeyboardKey.arrowDown;
      case 'arrowleft':
        return LogicalKeyboardKey.arrowLeft;
      case 'arrowright':
        return LogicalKeyboardKey.arrowRight;
      case 'home':
        return LogicalKeyboardKey.home;
      case 'end':
        return LogicalKeyboardKey.end;
      case 'pageup':
        return LogicalKeyboardKey.pageUp;
      case 'pagedown':
        return LogicalKeyboardKey.pageDown;
      default:
        return null;
    }
  }

  /// Validate that the key combination is valid
  static bool _isValidCombination(KeyCombination combination) {
    // Check for invalid key IDs (0x00000000 represents invalid keys)
    if (combination.key.keyId == 0x00000000) {
      return false;
    }

    // Cannot bind to modifier keys themselves
    final modifierKeys = [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.shiftRight,
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.metaRight,
    ];

    return !modifierKeys.contains(combination.key);
  }
}

/// Exception thrown when an invalid key binding is created
class InvalidKeyBindingException implements Exception {
  final String message;
  
  const InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}