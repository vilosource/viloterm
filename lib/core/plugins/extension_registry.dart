/// Extension points in the application
enum ExtensionPoint {
  command,
  menu,
  view,
  contentProvider,
  theme,
  language,
  debugger,
  formatter,
}

/// Extension contribution
class ExtensionContribution<T> {
  final ExtensionPoint point;
  final String id;
  final T contribution;
  final Map<String, dynamic> metadata;
  
  ExtensionContribution({
    required this.point,
    required this.id,
    required this.contribution,
    this.metadata = const {},
  });
}

/// Registry for managing extensions
class ExtensionRegistry {
  final Map<ExtensionPoint, List<ExtensionContribution>> _extensions = {};
  
  /// Register an extension contribution
  void registerExtension<T>(ExtensionContribution<T> extension) {
    _extensions.putIfAbsent(extension.point, () => []);
    _extensions[extension.point]!.add(extension);
  }
  
  /// Unregister an extension by ID
  void unregisterExtension(String id) {
    for (final point in _extensions.keys) {
      _extensions[point]?.removeWhere((ext) => ext.id == id);
    }
  }
  
  /// Get all extensions for a specific extension point
  List<ExtensionContribution<T>> getExtensions<T>(ExtensionPoint point) {
    final extensions = _extensions[point] ?? [];
    return extensions.cast<ExtensionContribution<T>>();
  }
  
  /// Clear all extensions
  void clear() {
    _extensions.clear();
  }
  
  /// Get all registered extension points
  Set<ExtensionPoint> getRegisteredPoints() {
    return _extensions.keys.toSet();
  }
  
  /// Check if an extension is registered
  bool isExtensionRegistered(String id) {
    for (final extensions in _extensions.values) {
      if (extensions.any((ext) => ext.id == id)) {
        return true;
      }
    }
    return false;
  }
}