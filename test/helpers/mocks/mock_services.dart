// Mock services for testing
// This file provides mock implementations of core services for testing purposes

import 'package:viloterm/core/services/service_locator.dart';

// Service Locator Mocks
abstract class IExampleService {
  String getValue();
  Future<void> initialize();
  Future<void> dispose();
}

class MockExampleService implements IExampleService {
  @override
  String getValue() => 'mock-value';
  
  @override
  Future<void> initialize() async {}
  
  @override
  Future<void> dispose() async {}
}

// Event Bus Mocks  
abstract class IEventBus {
  void emit<T>(String event, T data);
  Stream<T> on<T>(String event);
  void dispose();
}

class MockEventBus implements IEventBus {
  @override
  void emit<T>(String event, T data) {}
  
  @override
  Stream<T> on<T>(String event) => Stream.empty();
  
  @override
  void dispose() {}
}

// Mock Disposable Service
class MockDisposableService implements Disposable {
  bool isDisposed = false;
  
  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}

// Mock Initializable Service
class MockInitializableService implements Initializable {
  bool isInitialized = false;
  
  @override
  Future<void> initialize() async {
    isInitialized = true;
  }
}

// Basic test service without interfaces
class TestService {
  bool isInitialized = false;
  bool isDisposed = false;
}