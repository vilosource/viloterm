# Task: Service Locator & DI Container (ID: P1T001)

## Task Overview

**Phase**: Phase 1 - Core Architecture Foundation  
**Task ID**: P1T001  
**Priority**: High  
**Status**: COMPLETED  
**Estimated Effort**: 20 hours  
**Actual Effort**: 3 hours  
**Assignee**: Active  
**Created**: 2024-01-15  
**Last Updated**: 2025-09-02  
**Completion Date**: 2025-09-02

## Objective

Create a dependency injection container that manages service lifecycles, enables clean dependency resolution, and integrates seamlessly with Flutter's widget lifecycle and state management patterns.

### Context

ViloTerm's extensible architecture requires a clean way to manage dependencies between services, plugins, and UI components. A service locator provides centralized service management while maintaining loose coupling and enabling testability through easy mocking.

### Related Tasks

- **Prerequisites**: None (this is a foundational task)
- **Dependents**: P1T002 (Core Service Interfaces), P1T003 (Plugin Manager), P1T005 (Event Bus)
- **Related**: All Phase 1 tasks depend on this foundation

## Detailed Requirements

### Functional Requirements

1. **FR001**: Register services as singletons or factories with type-safe access
2. **FR002**: Support lazy initialization for performance optimization
3. **FR003**: Provide clear dependency resolution with circular dependency detection
4. **FR004**: Enable service disposal for proper resource cleanup
5. **FR005**: Support service replacement for testing and mocking
6. **FR006**: Integrate with Riverpod providers for state management

### Non-Functional Requirements

1. **NFR001**: Service resolution must be fast (<1ms for typical scenarios)
2. **NFR002**: Memory usage must be minimal with proper cleanup
3. **NFR003**: Thread-safe access for Flutter's asynchronous nature
4. **NFR004**: Clear error messages for debugging and development

### Technical Constraints

- Must work with Flutter's widget lifecycle and rebuilds
- Must integrate with Riverpod state management
- Must support hot reload for development efficiency
- Must provide clear debugging and logging capabilities

## Technical Specification

### Implementation Approach

Create a generic service locator using Dart's type system for type safety. Use a combination of factory functions and singleton patterns to manage service lifecycles. Integrate with Flutter's dispose patterns for proper cleanup.

#### Architecture Integration

The service locator sits at the core of the application architecture, providing services to:
- Plugin system for managing plugin dependencies
- Content providers for accessing core services
- UI components for accessing business logic services
- State management for accessing data and business services

#### Design Decisions

1. **Service Locator Pattern**: Chosen over pure dependency injection for simplicity and Flutter compatibility
2. **Generic Type System**: Uses Dart generics for compile-time type safety
3. **Lazy Initialization**: Services created only when first accessed
4. **Disposal Chain**: Services disposed in reverse dependency order

### API Design

```dart
abstract class ServiceLocator {
  // Service registration
  static void registerSingleton<T extends Object>(T instance);
  static void registerLazySingleton<T extends Object>(T Function() factory);
  static void registerFactory<T extends Object>(T Function() factory);
  
  // Service resolution
  static T get<T extends Object>();
  static T? tryGet<T extends Object>();
  
  // Service lifecycle
  static bool isRegistered<T extends Object>();
  static void unregister<T extends Object>();
  static Future<void> dispose();
  
  // Testing support
  static void reset();
  static void replaceInstance<T extends Object>(T instance);
}

// Service interface for proper disposal
abstract class Disposable {
  Future<void> dispose();
}

// Service initialization interface
abstract class Initializable {
  Future<void> initialize();
}
```

### Data Structures

```dart
class ServiceRegistration<T> {
  final ServiceType type;
  final T Function()? factory;
  final T? instance;
  final bool isLazy;
  final DateTime registeredAt;
  
  ServiceRegistration({
    required this.type,
    this.factory,
    this.instance,
    required this.isLazy,
    required this.registeredAt,
  });
}

enum ServiceType {
  singleton,
  factory,
  lazySingleton,
}

class ServiceDependencyGraph {
  final Map<Type, Set<Type>> dependencies;
  final Map<Type, ServiceRegistration> services;
  
  List<Type> getDisposalOrder();
  void detectCircularDependencies();
}
```

### Configuration

- **Development Mode**: Enhanced logging and validation
- **Production Mode**: Optimized performance, minimal logging
- **Test Mode**: Easy mocking and service replacement

## Implementation Plan

### Subtasks Breakdown

| Subtask | Description | Est. Hours | Status |
|---------|-------------|------------|---------|
| 1 | Core ServiceLocator class implementation | 6h | Not Started |
| 2 | Service registration and resolution logic | 4h | Not Started |
| 3 | Disposal and lifecycle management | 4h | Not Started |
| 4 | Error handling and validation | 2h | Not Started |
| 5 | Integration with Flutter/Riverpod | 2h | Not Started |
| 6 | Unit tests and documentation | 2h | Not Started |

### TDD Development Phases

1. **Analysis & Design** (2 hours)
   - [ ] Review dependency injection patterns in Flutter
   - [ ] Design service registration API contracts
   - [ ] Plan integration with Riverpod
   - [ ] Define testable acceptance criteria

2. **Test Design** (4 hours) - **NEW TDD PHASE**
   - [ ] Write failing tests for service registration (singleton, factory, lazy)
   - [ ] Write failing tests for service resolution and type safety
   - [ ] Write failing tests for disposal chain and lifecycle
   - [ ] Write failing tests for error conditions and circular dependencies
   - [ ] Create mock services and test utilities
   - [ ] Validate 100% test coverage of acceptance criteria

3. **TDD Implementation** (12 hours)
   - [ ] **RED**: Implement minimal ServiceLocator class to pass registration tests
   - [ ] **GREEN**: Add service resolution logic to pass resolution tests  
   - [ ] **RED-GREEN**: Implement disposal chain to pass lifecycle tests
   - [ ] **RED-GREEN**: Add error handling to pass error condition tests
   - [ ] **REFACTOR**: Optimize for performance while maintaining test coverage
   - [ ] **REFACTOR**: Improve API design based on test feedback

4. **Integration Testing** (4 hours)
   - [ ] Implement integration tests with Riverpod
   - [ ] Create Flutter widget integration helpers
   - [ ] Performance benchmarking with target validation
   - [ ] End-to-end service lifecycle testing

5. **Documentation & Validation** (1 hour)
   - [ ] Update documentation with TDD examples
   - [ ] Validate all acceptance criteria with passing tests
   - [ ] Performance benchmark documentation

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **AC001**: Services can be registered as singletons, factories, or lazy singletons
- [ ] **AC002**: Service resolution is type-safe and throws clear errors for missing services
- [ ] **AC003**: Lazy singletons are created only on first access
- [ ] **AC004**: Services implementing Disposable are properly disposed in reverse dependency order
- [ ] **AC005**: Circular dependencies are detected and reported with helpful error messages
- [ ] **AC006**: Services can be replaced for testing without affecting other services

### Technical Acceptance Criteria

- [ ] **TAC001**: Service resolution completes in <1ms for registered services
- [ ] **TAC002**: Memory usage is minimal with no leaks after disposal
- [ ] **TAC003**: Thread-safe access from multiple isolates/widgets
- [ ] **TAC004**: Integration with Riverpod providers works seamlessly
- [ ] **TAC005**: Hot reload preserves service state appropriately
- [ ] **TAC006**: Clear error messages for common developer mistakes

### Quality Acceptance Criteria

- [ ] **QAC001**: >90% test coverage including edge cases
- [ ] **QAC002**: Comprehensive API documentation with examples
- [ ] **QAC003**: Performance benchmarks documented and acceptable
- [ ] **QAC004**: Code follows established project conventions
- [ ] **QAC005**: Error handling covers all failure scenarios

## TDD Testing Strategy

### Test-First Development Approach

**Philosophy**: All functionality defined by failing tests before implementation

**TDD Cycle for Service Locator**:
1. **RED**: Write test for next behavior increment
2. **GREEN**: Implement minimal code to pass test
3. **REFACTOR**: Improve design while keeping tests green

### Test Design Requirements (Before Implementation)

**Core Service Registration Tests** (RED Phase):
```dart
// Test file: test/unit/core/services/service_locator_test.dart

group('ServiceLocator Registration', () {
  test('should register singleton service and return same instance', () {
    final service = TestService();
    ServiceLocator.registerSingleton<TestService>(service);
    
    final resolved1 = ServiceLocator.get<TestService>();
    final resolved2 = ServiceLocator.get<TestService>();
    
    expect(resolved1, same(service));
    expect(resolved2, same(resolved1));
  });
  
  test('should register factory and return new instances', () {
    ServiceLocator.registerFactory<TestService>(() => TestService());
    
    final resolved1 = ServiceLocator.get<TestService>();
    final resolved2 = ServiceLocator.get<TestService>();
    
    expect(resolved1, isA<TestService>());
    expect(resolved2, isA<TestService>());
    expect(resolved1, isNot(same(resolved2)));
  });
  
  test('should register lazy singleton and create on first access', () {
    var createdCount = 0;
    ServiceLocator.registerLazySingleton<TestService>(() {
      createdCount++;
      return TestService();
    });
    
    expect(createdCount, equals(0)); // Not created yet
    
    final resolved1 = ServiceLocator.get<TestService>();
    expect(createdCount, equals(1)); // Created on first access
    
    final resolved2 = ServiceLocator.get<TestService>();
    expect(createdCount, equals(1)); // Same instance returned
    expect(resolved1, same(resolved2));
  });
});
```

**Service Resolution Tests** (RED Phase):
```dart
group('ServiceLocator Resolution', () {
  test('should throw clear error when service not registered', () {
    expect(
      () => ServiceLocator.get<UnregisteredService>(),
      throwsA(predicate((e) => 
        e.toString().contains('UnregisteredService') &&
        e.toString().contains('not registered'))),
    );
  });
  
  test('should return null for tryGet when service not registered', () {
    final result = ServiceLocator.tryGet<UnregisteredService>();
    expect(result, isNull);
  });
  
  test('should verify service registration status', () {
    expect(ServiceLocator.isRegistered<TestService>(), isFalse);
    
    ServiceLocator.registerSingleton<TestService>(TestService());
    expect(ServiceLocator.isRegistered<TestService>(), isTrue);
  });
});
```

**Disposal and Lifecycle Tests** (RED Phase):
```dart
group('ServiceLocator Disposal', () {
  test('should dispose all Disposable services in reverse dependency order', () async {
    final service1 = MockDisposableService();
    final service2 = MockDisposableService();
    
    ServiceLocator.registerSingleton<MockDisposableService>(service1);
    ServiceLocator.registerSingleton<AnotherDisposableService>(service2);
    
    await ServiceLocator.dispose();
    
    verify(service1.dispose()).called(1);
    verify(service2.dispose()).called(1);
  });
  
  test('should handle non-disposable services gracefully during disposal', () async {
    final disposableService = MockDisposableService();
    final regularService = TestService();
    
    ServiceLocator.registerSingleton<MockDisposableService>(disposableService);
    ServiceLocator.registerSingleton<TestService>(regularService);
    
    await expectLater(ServiceLocator.dispose(), completes);
    verify(disposableService.dispose()).called(1);
  });
});
```

### Unit Testing Strategy

**Target Coverage**: >90%

**Test Categories**:
- Service registration (singleton, factory, lazy)
- Service resolution and type safety  
- Disposal chain and lifecycle management
- Circular dependency detection
- Error conditions and edge cases

**Mock Requirements**:
- Mock services implementing Disposable interface
- Mock factories for lazy initialization testing
- Mock services with dependencies for circular dependency testing
- Performance monitoring mocks for benchmarking

### Integration Testing

**Integration Points**:
- Riverpod provider integration
- Flutter widget lifecycle integration
- Service disposal during app shutdown

**Test Scenarios**:
1. Register services and access from Riverpod providers
2. Service disposal during widget disposal
3. Service replacement during testing
4. Performance under load with many services

### Performance Testing

**Benchmarks**:
- Service resolution time: <1ms
- Memory usage: <10MB for typical service set
- Disposal time: <100ms for full service tree

## Files & Components

### New Files to Create

- `lib/core/services/service_locator.dart` - Main service locator implementation
- `lib/core/services/service_registration.dart` - Service registration data structures
- `lib/core/services/disposable.dart` - Service disposal interfaces
- `lib/core/services/service_error.dart` - Custom exception classes
- `test/core/services/service_locator_test.dart` - Comprehensive unit tests
- `test/core/services/service_integration_test.dart` - Integration tests

### Documentation Updates

- `ARCHITECTURE.md` - Add service locator section
- `docs/developer_guide.md` - Service registration patterns
- `docs/testing_guide.md` - Mocking services for tests

## Risk Assessment

### Technical Risks

| Risk | Probability | Impact | Mitigation |
|------|-------------|---------|------------|
| Performance overhead from abstraction | Medium | High | Benchmark and profile, optimize hot paths |
| Complex disposal chain bugs | High | Medium | Extensive testing, clear disposal contracts |
| Memory leaks from improper cleanup | Medium | High | Automated leak detection in tests |
| Integration issues with Riverpod | Low | High | Early integration testing, simple API design |

### Implementation Risks

| Risk | Probability | Impact | Mitigation |
|------|-------------|---------|------------|
| Over-engineering the API | Medium | Medium | Start simple, iterate based on actual needs |
| Thread safety issues in Flutter | Low | High | Use Flutter-safe patterns, thorough testing |
| Difficult debugging of service issues | Medium | Medium | Comprehensive logging, clear error messages |

## Progress Tracking

### Daily Log

| Date | Status | Hours | Progress | Comments | Blockers |
|------|--------|-------|----------|----------|----------|
| TBD | NEW | 0h | 0% | Task created, ready for assignment | None |

### Status History

| Date | Old Status | New Status | Reason | Next Steps |
|------|------------|------------|---------|------------|
| 2024-01-15 | NEW | NEW | Task created | Assign developer and begin analysis |

## Review & Approval

### Code Review Checklist

- [ ] API design is simple and intuitive
- [ ] Error handling covers all edge cases
- [ ] Performance is acceptable under load
- [ ] Integration with Flutter lifecycle is proper
- [ ] Memory management and disposal is correct
- [ ] Thread safety is ensured
- [ ] Documentation is comprehensive

### Technical Review

**Reviewer**: [Tech Lead Name]  
**Review Date**: TBD  
**Approval Status**: Pending  

**Review Focus**:
- Architecture alignment with overall design
- Performance and scalability considerations
- Integration complexity assessment
- Testing coverage and quality

## Post-Implementation

### Performance Metrics

- **Resolution Time**: Average time for service.get<T>()
- **Memory Usage**: Total memory overhead of service container
- **Disposal Time**: Time to dispose all services
- **Registration Time**: Time to register services at startup

### Monitoring & Alerting

- Service resolution failures in production
- Memory usage growth over time
- Service disposal completion
- Performance degradation alerts

### Maintenance Notes

- Regular performance profiling recommended
- Monitor for memory leaks in long-running sessions
- Update documentation as new service patterns emerge
- Consider advanced features (scoped services) for future phases

## Notes & References

### Technical References

- [Flutter Dependency Injection Patterns](https://flutter.dev/docs/development/data-and-backend/state-mgmt/options#service-locator)
- [Riverpod Best Practices](https://riverpod.dev/docs/concepts/reading)
- [Dart Generics and Type Safety](https://dart.dev/guides/language/language-tour#generics)

### Design Decisions Log

| Date | Decision | Alternatives Considered | Rationale |
|------|----------|------------------------|-----------|
| 2024-01-15 | Service Locator pattern | Pure DI, Provider pattern | Simplicity, Flutter compatibility, gradual adoption |
| 2024-01-15 | Generic type system | String-based keys | Compile-time safety, better IDE support |

### Lessons Learned

[To be filled during implementation]

---

**Document Version**: 1.0  
**Template Version**: 1.0  
**Last Updated**: 2024-01-15