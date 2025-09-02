import 'dart:async';

/// Exception thrown when a service is not found in the locator
class ServiceNotFoundException implements Exception {
  final String message;
  ServiceNotFoundException(this.message);
  
  @override
  String toString() => 'ServiceNotFoundException: $message';
}

/// Exception thrown when trying to register a service that already exists
class ServiceAlreadyRegisteredException implements Exception {
  final String message;
  ServiceAlreadyRegisteredException(this.message);
  
  @override
  String toString() => 'ServiceAlreadyRegisteredException: $message';
}

/// Interface for services that can be disposed
abstract class Disposable {
  Future<void> dispose();
}

/// Interface for services that need initialization
abstract class Initializable {
  Future<void> initialize();
}

/// Factory function type for creating service instances
typedef FactoryFunc<T> = T Function();

/// Service registration entry
class _ServiceEntry<T> {
  final T? instance;
  final FactoryFunc<T>? factory;
  final bool isLazy;
  T? _lazyInstance;
  
  _ServiceEntry.singleton(this.instance)
      : factory = null,
        isLazy = false;
  
  _ServiceEntry.factory(this.factory)
      : instance = null,
        isLazy = false;
  
  _ServiceEntry.lazy(this.factory)
      : instance = null,
        isLazy = true;
  
  T getInstance() {
    if (instance != null) return instance!;
    if (isLazy) {
      _lazyInstance ??= factory!();
      return _lazyInstance!;
    }
    return factory!();
  }
  
  bool get isDisposable {
    final service = instance ?? _lazyInstance;
    return service is Disposable;
  }
  
  bool get isInitializable {
    final service = instance ?? _lazyInstance;
    return service is Initializable;
  }
  
  Future<void> dispose() async {
    final service = instance ?? _lazyInstance;
    if (service is Disposable) {
      await service.dispose();
    }
  }
  
  Future<void> initialize() async {
    final service = instance ?? _lazyInstance;
    if (service is Initializable) {
      await service.initialize();
    }
  }
}

/// Service Locator implementation for dependency injection
class ServiceLocator {
  static ServiceLocator? _instance;
  
  /// Get the singleton instance of ServiceLocator
  static ServiceLocator get instance {
    _instance ??= ServiceLocator();
    return _instance!;
  }
  
  final Map<String, _ServiceEntry> _services = {};
  
  /// Creates a new ServiceLocator instance
  ServiceLocator();
  
  /// Generate a key for storing services
  String _getKey<T>({String? instanceName}) {
    final typeName = T.toString();
    return instanceName != null ? '$typeName:$instanceName' : typeName;
  }
  
  /// Register a singleton service instance
  void registerSingleton<T extends Object>(
    T instance, {
    String? instanceName,
  }) {
    final key = _getKey<T>(instanceName: instanceName);
    
    if (_services.containsKey(key)) {
      throw ServiceAlreadyRegisteredException(
        'Service of type $T${instanceName != null ? ' with name "$instanceName"' : ''} is already registered',
      );
    }
    
    _services[key] = _ServiceEntry<T>.singleton(instance);
  }
  
  /// Register a factory function for creating service instances
  void registerFactory<T extends Object>(
    FactoryFunc<T> factory, {
    String? instanceName,
  }) {
    final key = _getKey<T>(instanceName: instanceName);
    
    if (_services.containsKey(key)) {
      throw ServiceAlreadyRegisteredException(
        'Service of type $T${instanceName != null ? ' with name "$instanceName"' : ''} is already registered',
      );
    }
    
    _services[key] = _ServiceEntry<T>.factory(factory);
  }
  
  /// Register a lazy singleton that is created on first access
  void registerLazySingleton<T extends Object>(
    FactoryFunc<T> factory, {
    String? instanceName,
  }) {
    final key = _getKey<T>(instanceName: instanceName);
    
    if (_services.containsKey(key)) {
      throw ServiceAlreadyRegisteredException(
        'Service of type $T${instanceName != null ? ' with name "$instanceName"' : ''} is already registered',
      );
    }
    
    _services[key] = _ServiceEntry<T>.lazy(factory);
  }
  
  /// Get a registered service
  T get<T extends Object>({String? instanceName}) {
    final key = _getKey<T>(instanceName: instanceName);
    final entry = _services[key];
    
    if (entry == null) {
      throw ServiceNotFoundException(
        'Service of type $T${instanceName != null ? ' with name "$instanceName"' : ''} is not registered',
      );
    }
    
    return entry.getInstance() as T;
  }
  
  /// Try to get a registered service, returns null if not found
  T? tryGet<T extends Object>({String? instanceName}) {
    try {
      return get<T>(instanceName: instanceName);
    } catch (_) {
      return null;
    }
  }
  
  /// Check if a service is registered
  bool isRegistered<T extends Object>({String? instanceName}) {
    final key = _getKey<T>(instanceName: instanceName);
    return _services.containsKey(key);
  }
  
  /// Replace an existing service instance
  void replaceInstance<T extends Object>(
    T instance, {
    String? instanceName,
  }) {
    final key = _getKey<T>(instanceName: instanceName);
    
    if (!_services.containsKey(key)) {
      throw ServiceNotFoundException(
        'Service of type $T${instanceName != null ? ' with name "$instanceName"' : ''} is not registered',
      );
    }
    
    _services[key] = _ServiceEntry<T>.singleton(instance);
  }
  
  /// Unregister a service
  void unregister<T extends Object>({String? instanceName}) {
    final key = _getKey<T>(instanceName: instanceName);
    _services.remove(key);
  }
  
  /// Initialize all services that implement Initializable
  Future<void> initializeAll() async {
    for (final entry in _services.values) {
      await entry.initialize();
    }
  }
  
  /// Dispose all services that implement Disposable
  Future<void> dispose() async {
    // Dispose in reverse order of registration
    final entries = _services.values.toList().reversed;
    for (final entry in entries) {
      await entry.dispose();
    }
    _services.clear();
  }
  
  /// Reset the service locator, removing all registrations
  void reset() {
    _services.clear();
  }
}