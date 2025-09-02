// Mock services for testing
// This file provides mock implementations of core services for testing purposes

import 'package:mockito/mockito.dart';

// Service Locator Mocks
abstract class IExampleService {
  String getValue();
  Future<void> initialize();
  Future<void> dispose();
}

class MockExampleService extends Mock implements IExampleService {}

// Event Bus Mocks  
abstract class IEventBus {
  void emit<T>(String event, T data);
  Stream<T> on<T>(String event);
  void dispose();
}

class MockEventBus extends Mock implements IEventBus {}

// Service interfaces for testing
abstract class Disposable {
  Future<void> dispose();
}

abstract class Initializable {
  Future<void> initialize();
}

class MockDisposableService extends Mock implements Disposable {}
class MockInitializableService extends Mock implements Initializable {}

// Test service with both interfaces
class TestService implements Disposable, Initializable {
  bool isInitialized = false;
  bool isDisposed = false;
  
  @override
  Future<void> initialize() async {
    isInitialized = true;
  }
  
  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}