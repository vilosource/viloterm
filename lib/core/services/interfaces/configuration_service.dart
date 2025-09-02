import 'dart:async';

/// Event emitted when configuration changes
class ConfigurationChangeEvent {
  final String key;
  final dynamic oldValue;
  final dynamic newValue;
  final DateTime timestamp;
  
  ConfigurationChangeEvent({
    required this.key,
    this.oldValue,
    this.newValue,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Interface for configuration management service
abstract class IConfigurationService {
  /// Stream of configuration change events
  Stream<ConfigurationChangeEvent> get configurationChanges;
  
  /// Get a configuration value
  T? getValue<T>(String key, {T? defaultValue});
  
  /// Set a configuration value
  Future<void> setValue<T>(String key, T value);
  
  /// Remove a configuration value
  Future<void> removeValue(String key);
  
  /// Get all values in a configuration section
  Map<String, dynamic> getSection(String section);
  
  /// Update all values in a configuration section
  Future<void> updateSection(String section, Map<String, dynamic> values);
  
  /// Load configuration from storage
  Future<void> loadConfiguration();
  
  /// Save configuration to storage
  Future<void> saveConfiguration();
  
  /// Reset configuration to defaults
  Future<void> resetToDefaults();
}