import 'package:flutter/services.dart';
import 'key_combination.dart';
import 'keyboard_manager.dart';

/// Represents a sequence of key combinations for multi-key shortcuts
class KeySequence {
  final List<KeyCombination> combinations;

  KeySequence(this.combinations) {
    if (combinations.isEmpty) {
      throw ArgumentError('Key sequence cannot be empty');
    }
    
    if (combinations.length > 10) {
      throw ArgumentError('Key sequence cannot be longer than 10 keys');
    }

    // Validate each combination - check for extremely unlikely invalid keys
    for (final combination in combinations) {
      // Basic validation - ensure key is not one of the special invalid markers
      if (combination.key.keyId == 0x00000000) {
        throw InvalidKeyBindingException('Invalid key in sequence');
      }
    }
  }

  /// Parse a key sequence from a string (e.g., "Ctrl+K, Ctrl+C")
  static KeySequence? parse(String sequence) {
    if (sequence.trim().isEmpty) return null;

    final parts = sequence.split(',').map((s) => s.trim()).toList();
    if (parts.isEmpty) return null;

    final combinations = <KeyCombination>[];

    for (final part in parts) {
      if (part.isEmpty) return null;
      
      final combo = KeyCombination.parse(part);
      if (combo == null) return null;
      
      combinations.add(combo);
    }

    if (combinations.isEmpty) return null;

    return KeySequence(combinations);
  }

  /// Convert sequence to string representation
  String toKey() {
    return combinations.map((c) => c.toKey()).join(', ');
  }

  /// Check if this sequence matches a list of key combinations
  bool matches(List<KeyCombination> keys) {
    if (keys.length != combinations.length) return false;

    for (int i = 0; i < combinations.length; i++) {
      if (combinations[i] != keys[i]) return false;
    }

    return true;
  }

  /// Check if the given keys form a prefix of this sequence
  bool isPrefix(List<KeyCombination> keys) {
    if (keys.length > combinations.length) return false;
    if (keys.isEmpty) return true; // Empty is always a prefix

    for (int i = 0; i < keys.length; i++) {
      if (combinations[i] != keys[i]) return false;
    }

    return true;
  }

  /// Get the length of this sequence
  int get length => combinations.length;

  /// Check if this sequence is complete given the current keys
  bool isComplete(List<KeyCombination> keys) {
    return matches(keys);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! KeySequence) return false;
    
    if (other.combinations.length != combinations.length) return false;
    
    for (int i = 0; i < combinations.length; i++) {
      if (combinations[i] != other.combinations[i]) return false;
    }
    
    return true;
  }

  @override
  int get hashCode {
    int hash = 0;
    for (final combination in combinations) {
      hash ^= combination.hashCode;
    }
    return hash;
  }

  @override
  String toString() => toKey();
}