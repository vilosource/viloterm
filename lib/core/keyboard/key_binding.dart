import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/keyboard/key_context.dart';

/// Represents the source of a key binding
enum BindingSource {
  default_('default'),
  user('user'),
  extension('extension'),
  system('system');

  final String value;
  const BindingSource(this.value);

  @override
  String toString() => value;

  static BindingSource fromString(String value) {
    return BindingSource.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BindingSource.default_,
    );
  }
}

/// Represents the priority of a key binding
enum BindingPriority {
  low(0),
  normal(1),
  high(2),
  critical(3);

  final int value;
  const BindingPriority(this.value);

  @override
  String toString() => name;

  static BindingPriority fromString(String value) {
    return BindingPriority.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BindingPriority.normal,
    );
  }
}


/// Evaluates context expressions for key bindings
class ContextEvaluator {
  /// Evaluates a when expression against a context
  static bool evaluate(String expression, KeyContext context) {
    if (expression.isEmpty) return true;
    
    // Handle OR expressions (||)
    if (expression.contains('||')) {
      final parts = expression.split('||');
      return parts.any((part) => evaluate(part.trim(), context));
    }
    
    // Handle AND expressions (&&)
    if (expression.contains('&&')) {
      final parts = expression.split('&&');
      return parts.every((part) => evaluate(part.trim(), context));
    }
    
    // Handle NOT expressions (!)
    if (expression.startsWith('!')) {
      final subExpr = expression.substring(1).trim();
      return !evaluate(subExpr, context);
    }
    
    // Simple context variable
    return context.getBool(expression.trim());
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

  /// Generates a unique key for this binding
  String toKey() {
    final context = when ?? 'global';
    return '${keyCombination.toKey()}:$context';
  }

  /// Checks if this binding matches the given context
  bool matchesContext(KeyContext context) {
    if (when == null) return true;
    return ContextEvaluator.evaluate(when!, context);
  }

  /// Creates a copy with modified properties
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

  /// Converts to JSON representation
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'commandId': commandId,
      'keyCombination': keyCombination.toKey(),
    };
    
    if (when != null) json['when'] = when;
    if (parameters.isNotEmpty) json['parameters'] = parameters;
    if (source != BindingSource.default_) json['source'] = source.value;
    if (priority != BindingPriority.normal) json['priority'] = priority.name;
    if (description != null) json['description'] = description;
    
    return json;
  }

  /// Creates from JSON representation
  factory KeyBinding.fromJson(Map<String, dynamic> json) {
    return KeyBinding(
      id: json['id'] as String,
      commandId: json['commandId'] as String,
      keyCombination: KeyCombination.parse(json['keyCombination'] as String)!,
      when: json['when'] as String?,
      parameters: (json['parameters'] as Map<String, dynamic>?) ?? const {},
      source: json['source'] != null 
          ? BindingSource.fromString(json['source'] as String)
          : BindingSource.default_,
      priority: json['priority'] != null
          ? BindingPriority.fromString(json['priority'] as String)
          : BindingPriority.normal,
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
  int get hashCode {
    return Object.hash(
      id,
      commandId,
      keyCombination,
      when,
      Object.hashAll(parameters.entries),
      source,
      priority,
      description,
    );
  }

  @override
  String toString() {
    return 'KeyBinding(id: $id, command: $commandId, key: ${keyCombination.toKey()}, when: $when)';
  }

  /// Helper to compare maps for equality
  static bool _mapsEqual(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || a[key] != b[key]) return false;
    }
    return true;
  }
}