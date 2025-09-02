/// Abstract interface for application settings
abstract class ISettingsService {
  /// Gets a setting value
  Future<T?> get<T>(String key);
  
  /// Sets a setting value
  Future<void> set<T>(String key, T value);
  
  /// Removes a setting
  Future<void> remove(String key);
  
  /// Clears all settings
  Future<void> clear();
  
  /// Checks if a setting exists
  Future<bool> has(String key);
  
  /// Gets all settings as a map
  Future<Map<String, dynamic>> getAll();
  
  /// Imports settings from a map
  Future<void> importSettings(Map<String, dynamic> settings);
  
  /// Exports settings to a file
  Future<void> exportSettings(String filePath);
  
  /// Loads settings from a file
  Future<void> loadSettings(String filePath);
  
  /// Resets settings to defaults
  Future<void> resetToDefaults();
  
  /// Listens to setting changes
  Stream<SettingChangedEvent> get onSettingChanged;
}

/// Event emitted when a setting changes
class SettingChangedEvent {
  final String key;
  final dynamic oldValue;
  final dynamic newValue;
  
  SettingChangedEvent({
    required this.key,
    this.oldValue,
    this.newValue,
  });
}