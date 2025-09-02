import 'dart:async';

/// Interface for services that require initialization
abstract class Initializable {
  /// Whether the service is initialized
  bool get isInitialized;
  
  /// Initialize the service
  Future<void> initialize();
}

/// Interface for services that require cleanup
abstract class Disposable {
  /// Whether the service is disposed
  bool get isDisposed;
  
  /// Dispose the service and clean up resources
  Future<void> dispose();
}

/// Interface for services with configurable settings
abstract class Configurable<T> {
  /// Current configuration
  T get configuration;
  
  /// Update the configuration
  Future<void> updateConfiguration(T config);
  
  /// Reset configuration to defaults
  Future<void> resetConfiguration();
}

/// Service status enumeration
enum ServiceStatus {
  uninitialized,
  initializing,
  ready,
  error,
  disposing,
  disposed,
}

/// Base class for all services
abstract class ServiceBase implements Initializable, Disposable {
  /// Current service status
  ServiceStatus get status;
  
  /// Stream of status changes
  Stream<ServiceStatus> get statusChanges;
  
  /// Service name for identification
  String get serviceName;
  
  /// Restart the service
  Future<void> restart();
  
  /// Get health status information
  Map<String, dynamic> getHealthStatus();
}