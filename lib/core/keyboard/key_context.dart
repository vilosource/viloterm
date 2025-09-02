/// Represents the current context for key binding evaluation
class KeyContext {
  final Map<String, dynamic> variables;

  KeyContext(this.variables);

  /// Get a variable value
  dynamic get(String name) {
    return variables[name];
  }

  /// Check if a variable exists
  bool has(String name) {
    return variables.containsKey(name);
  }

  /// Get a boolean value with default false
  bool getBool(String name) {
    final value = variables[name];
    if (value is bool) return value;
    return false;
  }

  /// Get a string value with default empty string
  String getString(String name) {
    final value = variables[name];
    if (value is String) return value;
    return value?.toString() ?? '';
  }

  /// Get a numeric value with default 0
  num getNumber(String name) {
    final value = variables[name];
    if (value is num) return value;
    return 0;
  }

  /// Set a variable
  void set(String name, dynamic value) {
    variables[name] = value;
  }

  /// Remove a variable
  void remove(String name) {
    variables.remove(name);
  }

  /// Clear all variables
  void clear() {
    variables.clear();
  }

  /// Merge another context into this one
  void merge(KeyContext other) {
    variables.addAll(other.variables);
  }

  @override
  String toString() => 'KeyContext($variables)';
}