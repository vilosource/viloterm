// Mock services for testing

import 'package:viloterm/core/services/service_locator.dart';

/// Simple test service for ServiceLocator tests
class TestService {
  final String name;
  bool isDisposed = false;
  TestService([this.name = 'test']);
}

/// Mock service that implements Initializable
class MockInitializableService implements Initializable {
  bool isInitialized = false;

  @override
  Future<void> initialize() async {
    isInitialized = true;
  }
}

/// Mock service that implements Disposable
class MockDisposableService implements Disposable {
  bool isDisposed = false;

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}

/// Example service interface for testing
abstract class IExampleService {
  String get name;
}

/// Mock implementation of example service
class MockExampleService implements IExampleService {
  @override
  final String name = 'mock';
}