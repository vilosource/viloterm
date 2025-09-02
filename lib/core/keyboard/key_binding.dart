import 'dart:convert';
import 'key_combination.dart';
import 'key_context.dart';
import 'context_evaluator.dart';

/// Represents the source of a key binding
enum BindingSource {
  default_('default'),
  user('user'),
  plugin('plugin');

  const BindingSource(this.value);
  final String value;

  static BindingSource fromString(String value) {
    switch (value) {
      case 'user':
        return BindingSource.user;
      case 'plugin':
        return BindingSource.plugin;
      case 'default':
      default:
        return BindingSource.default_;
    }
  }
}

/// Represents the priority of a key binding
enum BindingPriority {
  low(0, 'low'),
  normal(10, 'normal'),
  high(20, 'high'),
  user(30, 'user');

  const BindingPriority(this.value, this.stringValue);
  final int value;
  final String stringValue;

  static BindingPriority fromString(String value) {
    switch (value) {
      case 'low':
        return BindingPriority.low;
      case 'high':
        return BindingPriority.high;
      case 'user':
        return BindingPriority.user;
      case 'normal':
      default:
        return BindingPriority.normal;
    }
  }
}

/// Represents a key binding that maps a key combination to a command
class KeyBinding {
  final String id;
  final String commandId;
  final KeyCombination keyCombination;
  final String? when;
  final Map<String, dynamic> parameters;
  final BindingSource source;
  final BindingPriority priority;
  final String? description;

  const KeyBinding({
    required this.id,
    required this.commandId,
    required this.keyCombination,
    this.when,
    this.parameters = const {},
    this.source = BindingSource.default_,
    this.priority = BindingPriority.normal,
    this.description,
  });

  /// Create a key for this binding (combination + context)
  String toKey() {
    return '${keyCombination.toKey()}:${when ?? "global"}';
  }

  /// Check if this binding matches the given context
  bool matchesContext(KeyContext context) {
    if (when == null) return true;
    
    try {
      return ContextEvaluator.evaluate(when!, context);
    } catch (e) {
      return false;
    }
  }

  /// Create a copy with optional overrides
  KeyBinding copyWith({
    String? id,
    String? commandId,
    KeyCombination? keyCombination,
    String? when,
    Map<String, dynamic>? parameters,
    BindingSource? source,
    BindingPriority? priority,
    String? description,
  }) {
    return KeyBinding(
      id: id ?? this.id,
      commandId: commandId ?? this.commandId,
      keyCombination: keyCombination ?? this.keyCombination,
      when: when ?? this.when,
      parameters: parameters ?? this.parameters,
      source: source ?? this.source,
      priority: priority ?? this.priority,
      description: description ?? this.description,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'commandId': commandId,
      'key': keyCombination.toKey(),
      if (when != null) 'when': when,
      if (parameters.isNotEmpty) 'parameters': parameters,
      'source': source.value,
      'priority': priority.stringValue,
      if (description != null) 'description': description,
    };
  }

  /// Create from JSON
  factory KeyBinding.fromJson(Map<String, dynamic> json) {
    final keyStr = json['key'] as String;
    final keyCombination = KeyCombination.parse(keyStr);
    
    if (keyCombination == null) {
      throw ArgumentError('Invalid key combination in JSON: $keyStr');
    }

    final id = json['id'] as String;
    final commandId = json['commandId'] as String;
    
    if (id.isEmpty || commandId.isEmpty) {
      throw ArgumentError('ID and commandId cannot be empty');
    }

    // Validate context expression if present
    final when = json['when'] as String?;
    if (when != null && when.isNotEmpty) {
      try {
        // Test parse the expression with empty context
        ContextEvaluator.evaluate(when, KeyContext({}));
      } catch (e) {
        throw InvalidContextExpressionException('Invalid context expression: $when');
      }
    }

    return KeyBinding(
      id: id,
      commandId: commandId,
      keyCombination: keyCombination,
      when: when,
      parameters: (json['parameters'] as Map<String, dynamic>?) ?? {},
      source: BindingSource.fromString(json['source'] as String? ?? 'default'),
      priority: BindingPriority.fromString(json['priority'] as String? ?? 'normal'),
      description: json['description'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is KeyBinding &&
        other.id == id &&
        other.commandId == commandId &&
        other.keyCombination == keyCombination &&
        other.when == when &&
        _mapsEqual(other.parameters, parameters) &&
        other.source == source &&
        other.priority == priority &&
        other.description == description;
  }

  @override
  int get hashCode => Object.hash(
    id,
    commandId,
    keyCombination,
    when,
    parameters,
    source,
    priority,
    description,
  );

  @override
  String toString() => 'KeyBinding($id: ${keyCombination.toKey()} -> $commandId)';

  /// Helper to compare maps
  bool _mapsEqual(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}

/// Exception thrown when an invalid context expression is used
class InvalidContextExpressionException implements Exception {
  final String message;
  
  const InvalidContextExpressionException(this.message);
  
  @override
  String toString() => 'InvalidContextExpressionException: $message';
}