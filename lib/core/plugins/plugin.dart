/// Base plugin interface
abstract class Plugin {
  /// Unique plugin identifier
  String get id;
  
  /// Display name of the plugin
  String get name;
  
  /// Plugin version
  String get version;
  
  /// List of plugin IDs this plugin depends on
  List<String> get dependencies;
  
  /// Plugin metadata
  PluginMetadata get metadata;
  
  /// Initialize the plugin
  Future<void> initialize();
  
  /// Activate the plugin
  Future<void> activate();
  
  /// Deactivate the plugin
  Future<void> deactivate();
  
  /// Dispose the plugin and clean up resources
  Future<void> dispose();
}

/// Plugin metadata
class PluginMetadata {
  final String author;
  final String description;
  final String homepage;
  final List<String> keywords;
  final Map<String, dynamic> configuration;
  
  const PluginMetadata({
    required this.author,
    required this.description,
    this.homepage = '',
    this.keywords = const [],
    this.configuration = const {},
  });
}

/// Plugin status enumeration
enum PluginStatus {
  unloaded,
  loading,
  active,
  inactive,
  failed,
  disposed,
}

/// Plugin error information
class PluginError {
  final String pluginId;
  final String message;
  final Object? error;
  final StackTrace? stackTrace;
  final DateTime timestamp;
  
  PluginError({
    required this.pluginId,
    required this.message,
    this.error,
    this.stackTrace,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}