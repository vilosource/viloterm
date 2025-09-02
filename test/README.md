# ViloTerm Testing Infrastructure

This directory contains the comprehensive testing infrastructure for ViloTerm, implementing Test-Driven Development (TDD) methodologies integrated with our phase management system.

## Directory Structure

```
test/
├── unit/                           # Pure unit tests (no Flutter dependencies)
│   ├── core/
│   │   ├── services/               # Service layer unit tests
│   │   ├── plugins/                # Plugin system unit tests
│   │   └── commands/               # Command system unit tests
│   └── content_providers/          # Content provider logic tests
├── widget/                        # Flutter widget tests
│   ├── widgets/                   # Individual widget tests
│   └── content_providers/         # Content provider UI tests
├── integration/                   # Cross-component integration tests
├── performance/                   # Performance benchmarking tests
└── helpers/                      # Shared testing utilities
    ├── mocks/                    # Mock implementations
    ├── builders/                 # Test data builders
    └── matchers/                 # Custom test matchers
```

## Testing Approach

### Test-Driven Development Workflow

1. **RED**: Write failing test that defines expected behavior
2. **GREEN**: Write minimal code to make the test pass
3. **REFACTOR**: Improve design while keeping tests green

### Test Categories

#### Unit Tests (`test/unit/`)
- **Pure Logic Testing**: No Flutter dependencies
- **Service Contracts**: Test service interfaces and implementations
- **Plugin System**: Test plugin lifecycle and registry
- **Business Logic**: Test core application logic

#### Widget Tests (`test/widget/`)
- **UI Component Testing**: Test widget rendering and interaction
- **State Management**: Test widget state changes
- **User Interaction**: Test tap, scroll, and input handling

#### Integration Tests (`test/integration/`)
- **Cross-Component**: Test service interactions
- **End-to-End Workflows**: Test complete user scenarios
- **System Integration**: Test external dependencies

#### Performance Tests (`test/performance/`)
- **Benchmarking**: Measure performance of critical components
- **Memory Usage**: Monitor memory consumption
- **Load Testing**: Test under stress conditions

## Test Helpers

### Mocks (`test/helpers/mocks/`)
- **mock_services.dart**: Mock implementations of core services
- **mock_plugins.dart**: Mock plugins for testing plugin system

### Builders (`test/helpers/builders/`)
- **test_data_builders.dart**: Fluent API for creating test data
- Uses builder pattern for readable test setup

### Custom Matchers (`test/helpers/matchers/`)
- **custom_matchers.dart**: Domain-specific matchers for ViloTerm
- Provides readable assertions for plugin states, services, etc.

## Running Tests

### All Tests
```bash
flutter test
```

### Specific Test Categories
```bash
# Unit tests only
flutter test test/unit/

# Widget tests only
flutter test test/widget/

# Integration tests only
flutter test test/integration/

# Performance tests only
flutter test test/performance/
```

### Coverage Reports
```bash
# Generate coverage
flutter test --coverage

# View coverage report
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## Coverage Targets

| Component Type | Unit Tests | Integration Tests | Widget Tests |
|----------------|------------|-------------------|--------------|
| **Core Services** | >90% | >80% | N/A |
| **Plugin System** | >85% | >75% | N/A |
| **Content Providers** | >80% | >70% | >85% |
| **UI Widgets** | >75% | >60% | >90% |

## Test Writing Guidelines

### Test Naming Convention
- Test files: `{component_name}_test.dart`
- Test groups: `describe('{ComponentName}', () => {});`
- Test cases: `test('should {expected_behavior} when {condition}', () => {});`

### Test Structure (AAA Pattern)
```dart
test('should resolve registered service when requesting by type', () {
  // Arrange
  final service = TestService();
  ServiceLocator.registerSingleton<TestService>(service);
  
  // Act
  final resolved = ServiceLocator.get<TestService>();
  
  // Assert
  expect(resolved, equals(service));
});
```

### Using Test Helpers
```dart
// Using builders for readable test setup
test('should initialize plugin with dependencies', () {
  final plugin = MockPluginBuilder()
      .withId('test-plugin')
      .withDependencies(['core-service'])
      .build();
  
  // Test plugin initialization...
});

// Using custom matchers
expect(plugin, isInitialized());
expect(contentProvider, canHandleFile('test.md'));
```

## Mock Strategy

### Service Mocking
- All services implement interfaces for easy mocking
- Use `MockExampleService extends Mock implements IExampleService`
- Mock external dependencies to isolate components under test

### Plugin Mocking
- Mock plugins implement full plugin lifecycle
- Test plugins provide controlled behavior for testing framework
- Use failing plugins to test error handling

### Widget Mocking
- Mock services through dependency injection
- Use `ServiceLocator.replaceInstance()` for widget tests
- Provide test-specific implementations for UI testing

## Performance Testing

### Benchmarking Framework
```dart
import 'package:benchmark_harness/benchmark_harness.dart';

class ServiceLocatorBenchmark extends BenchmarkBase {
  ServiceLocatorBenchmark() : super('ServiceLocator.get');
  
  @override
  void run() {
    ServiceLocator.get<ExampleService>();
  }
  
  @override
  void setup() {
    ServiceLocator.registerSingleton<ExampleService>(ExampleService());
  }
}
```

### Performance Targets
- Service resolution: <1ms
- Plugin loading: <100ms per plugin
- Widget rendering: <16ms (60 FPS)
- Memory usage: <10MB overhead for services

## Continuous Integration

Tests run automatically on:
- Pull request creation
- Push to main branch
- Nightly builds for performance regression

### CI Pipeline
1. **Unit Tests**: Fast feedback on core logic
2. **Widget Tests**: UI component validation
3. **Integration Tests**: Cross-component validation
4. **Performance Tests**: Benchmark validation
5. **Coverage Validation**: Ensure coverage targets met

## Best Practices

### Test Independence
- Each test should be independent and repeatable
- Use `setUp()` and `tearDown()` for test isolation
- Clean up resources after each test

### Test Readability
- Use descriptive test names that explain the scenario
- Group related tests using `group()` or `describe()`
- Use custom matchers for domain-specific assertions

### Test Maintainability
- Keep tests simple and focused on one aspect
- Use test helpers to reduce duplication
- Update tests alongside code changes

### Performance Considerations
- Keep unit tests fast (<100ms each)
- Use mocks to avoid expensive operations
- Separate slow integration tests from fast unit tests

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Maintained By**: Technical Lead