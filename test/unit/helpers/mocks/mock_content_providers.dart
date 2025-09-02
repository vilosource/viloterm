// Mock classes for content provider testing
// Using simple class extensions instead of mockito for easier setup

import 'package:flutter/material.dart';
import 'package:viloterm/core/services/service_locator.dart';

/// Mock ServiceLocator for testing
class MockServiceLocator implements ServiceLocator {
  final Map<String, dynamic> _services = {};

  @override
  T get<T extends Object>({String? instanceName}) {
    final key = instanceName ?? T.toString();
    if (_services.containsKey(key)) {
      return _services[key] as T;
    }
    throw ServiceNotFoundException('Service $key not found');
  }

  @override
  T? tryGet<T extends Object>({String? instanceName}) {
    final key = instanceName ?? T.toString();
    return _services[key] as T?;
  }

  @override
  void registerSingleton<T extends Object>(T service, {String? instanceName}) {
    final key = instanceName ?? T.toString();
    _services[key] = service;
  }

  @override
  void registerFactory<T extends Object>(T Function() factory, {String? instanceName}) {
    final key = instanceName ?? T.toString();
    _services[key] = factory();
  }

  @override
  void registerLazySingleton<T extends Object>(T Function() factory, {String? instanceName}) {
    final key = instanceName ?? T.toString();
    _services[key] = factory;
  }

  @override
  bool isRegistered<T extends Object>({String? instanceName}) {
    final key = instanceName ?? T.toString();
    return _services.containsKey(key);
  }

  @override
  void unregister<T extends Object>({String? instanceName}) {
    final key = instanceName ?? T.toString();
    _services.remove(key);
  }

  @override
  void replaceInstance<T extends Object>(T instance, {String? instanceName}) {
    final key = instanceName ?? T.toString();
    _services[key] = instance;
  }

  @override
  void reset() {
    _services.clear();
  }

  @override
  Future<void> initializeAll() async {
    // Mock initialization
  }

  @override
  Future<void> dispose() async {
    _services.clear();
  }
}

/// Mock BuildContext for testing
class MockBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}