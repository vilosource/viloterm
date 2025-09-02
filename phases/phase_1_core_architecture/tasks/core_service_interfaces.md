# P1T002: Core Service Interfaces

## Task Overview

**Task ID**: P1T002  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T001 (Service Locator & DI Container)  
**Estimated Hours**: 16 hours  
**Actual Hours**: 2 hours  
**Priority**: Critical  
**Status**: COMPLETED  
**Completion Date**: 2025-09-02

## Objective

Define and implement core service interfaces that establish contracts for all major system services, ensuring consistent patterns across the application and enabling easy testing through interface-based mocking.

## Architecture Alignment

This task directly supports the plugin-based architecture by:
- Establishing clear service contracts for dependency injection
- Enabling service substitution and mocking for testing
- Providing consistent patterns for all services
- Supporting the Service Locator pattern with typed interfaces

## Requirements

### Functional Requirements

1. **Service Interface Definitions**
   - `ITabManager`: Tab lifecycle and management
   - `ILayoutService`: Pane splitting and layout management
   - `IThemeService`: Theme management and application
   - `IConfigurationService`: Application settings and preferences
   - `IFileService`: File system operations
   - `INotificationService`: User notifications and alerts
   - `ICommandService`: Command execution and registration

2. **Lifecycle Interfaces**
   - `Initializable`: Services requiring async initialization
   - `Disposable`: Services requiring cleanup
   - `Configurable`: Services with runtime configuration

3. **Common Patterns**
   - Observable state changes using streams
   - Async operation support
   - Error handling contracts
   - Service status reporting

### Non-Functional Requirements

- **Testability**: All interfaces must be easily mockable
- **Type Safety**: Strong typing with generics where applicable
- **Documentation**: Complete API documentation with examples
- **Consistency**: Uniform patterns across all interfaces

## API Design

### Core Service Interfaces

```dart
// lib/core/services/interfaces/tab_manager.dart
abstract class ITabManager {
  Stream<TabEvent> get tabEvents;
  List<TabModel> get tabs;
  TabModel? get activeTab;
  
  Future<TabModel> createTab({
    required String title,
    required String contentType,
    Map<String, dynamic>? metadata,
  });
  
  Future<void> closeTab(String tabId);
  Future<void> activateTab(String tabId);
  Future<void> moveTab(String tabId, int newIndex);
  Future<void> duplicateTab(String tabId);
  
  bool canCloseTab(String tabId);
  Future<bool> saveTab(String tabId);
  Future<void> saveAllTabs();
}

// lib/core/services/interfaces/layout_service.dart
abstract class ILayoutService {
  Stream<LayoutEvent> get layoutEvents;
  LayoutModel get currentLayout;
  
  Future<void> splitPane({
    required String paneId,
    required SplitDirection direction,
    double? ratio,
  });
  
  Future<void> closePane(String paneId);
  Future<void> focusPane(String paneId);
  Future<void> resizePane(String paneId, Size newSize);
  
  Future<void> saveLayout(String name);
  Future<void> loadLayout(String name);
  List<String> getSavedLayouts();
}

// lib/core/services/interfaces/theme_service.dart
abstract class IThemeService {
  Stream<ThemeData> get themeChanges;
  ThemeData get currentTheme;
  ThemeMode get themeMode;
  
  Future<void> setTheme(String themeId);
  Future<void> setThemeMode(ThemeMode mode);
  Future<void> registerTheme(String id, ThemeData theme);
  
  List<String> getAvailableThemes();
  bool isThemeRegistered(String themeId);
}

// lib/core/services/interfaces/configuration_service.dart
abstract class IConfigurationService {
  Stream<ConfigurationChangeEvent> get configurationChanges;
  
  T? getValue<T>(String key, {T? defaultValue});
  Future<void> setValue<T>(String key, T value);
  Future<void> removeValue(String key);
  
  Map<String, dynamic> getSection(String section);
  Future<void> updateSection(String section, Map<String, dynamic> values);
  
  Future<void> loadConfiguration();
  Future<void> saveConfiguration();
  Future<void> resetToDefaults();
}
```

### Lifecycle Interfaces

```dart
// lib/core/services/interfaces/lifecycle.dart
abstract class Initializable {
  bool get isInitialized;
  Future<void> initialize();
}

abstract class Disposable {
  bool get isDisposed;
  Future<void> dispose();
}

abstract class Configurable<T> {
  T get configuration;
  Future<void> updateConfiguration(T config);
  Future<void> resetConfiguration();
}

// Service status reporting
enum ServiceStatus {
  uninitialized,
  initializing,
  ready,
  error,
  disposing,
  disposed,
}

abstract class ServiceBase implements Initializable, Disposable {
  ServiceStatus get status;
  Stream<ServiceStatus> get statusChanges;
  String get serviceName;
  
  Future<void> restart();
  Map<String, dynamic> getHealthStatus();
}
```

## TDD Development Phases

### 1. **Analysis & Design** (2 hours)
   - [ ] Review service patterns in VSCode and other IDEs
   - [ ] Define complete interface contracts
   - [ ] Plan integration with Service Locator
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (3 hours) - **TDD Phase**
   - [ ] Write failing tests for ITabManager interface
   - [ ] Write failing tests for ILayoutService interface
   - [ ] Write failing tests for IThemeService interface
   - [ ] Write failing tests for IConfigurationService interface
   - [ ] Write failing tests for lifecycle interfaces
   - [ ] Create mock implementations for all interfaces
   - [ ] Validate 100% test coverage of interface contracts

### 3. **TDD Implementation** (8 hours)
   - [ ] **RED**: Create interface definitions to compile tests
   - [ ] **GREEN**: Implement mock services to pass basic tests
   - [ ] **RED-GREEN**: Add stream support for state changes
   - [ ] **RED-GREEN**: Implement lifecycle interface patterns
   - [ ] **REFACTOR**: Optimize interface design based on test feedback
   - [ ] **REFACTOR**: Ensure consistency across all interfaces

### 4. **Integration Testing** (2 hours)
   - [ ] Test interface registration with Service Locator
   - [ ] Validate mock substitution for testing
   - [ ] Test lifecycle management patterns
   - [ ] Performance validation of interface patterns

### 5. **Documentation & Validation** (1 hour)
   - [ ] Complete API documentation with examples
   - [ ] Create interface implementation guide
   - [ ] Validate all acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/core/services/interfaces/tab_manager_test.dart

group('ITabManager Interface', () {
  late MockTabManager tabManager;
  
  setUp(() {
    tabManager = MockTabManager();
  });
  
  test('should create new tab with required properties', () async {
    when(tabManager.createTab(
      title: 'Test Tab',
      contentType: 'terminal',
      metadata: {'path': '/test'},
    )).thenAnswer((_) async => TabModel(
      id: 'tab-1',
      title: 'Test Tab',
      contentType: 'terminal',
      metadata: {'path': '/test'},
    ));
    
    final tab = await tabManager.createTab(
      title: 'Test Tab',
      contentType: 'terminal',
      metadata: {'path': '/test'},
    );
    
    expect(tab.id, isNotEmpty);
    expect(tab.title, equals('Test Tab'));
    expect(tab.contentType, equals('terminal'));
    expect(tab.metadata['path'], equals('/test'));
  });
  
  test('should emit events on tab changes', () async {
    final events = <TabEvent>[];
    tabManager.tabEvents.listen(events.add);
    
    await tabManager.createTab(title: 'Tab 1', contentType: 'welcome');
    await tabManager.activateTab('tab-1');
    await tabManager.closeTab('tab-1');
    
    expect(events, hasLength(3));
    expect(events[0].type, equals(TabEventType.created));
    expect(events[1].type, equals(TabEventType.activated));
    expect(events[2].type, equals(TabEventType.closed));
  });
});

// test/unit/core/services/interfaces/lifecycle_test.dart

group('Service Lifecycle Interfaces', () {
  test('should implement Initializable interface', () async {
    final service = MockInitializableService();
    
    expect(service.isInitialized, isFalse);
    
    await service.initialize();
    
    expect(service.isInitialized, isTrue);
    expect(() => service.initialize(), throwsStateError); // Already initialized
  });
  
  test('should implement Disposable interface', () async {
    final service = MockDisposableService();
    
    expect(service.isDisposed, isFalse);
    
    await service.dispose();
    
    expect(service.isDisposed, isTrue);
    expect(() => service.dispose(), throwsStateError); // Already disposed
  });
  
  test('should implement ServiceBase with status reporting', () async {
    final service = MockServiceBase();
    final statuses = <ServiceStatus>[];
    
    service.statusChanges.listen(statuses.add);
    
    expect(service.status, equals(ServiceStatus.uninitialized));
    
    await service.initialize();
    expect(service.status, equals(ServiceStatus.ready));
    
    await service.dispose();
    expect(service.status, equals(ServiceStatus.disposed));
    
    expect(statuses, equals([
      ServiceStatus.initializing,
      ServiceStatus.ready,
      ServiceStatus.disposing,
      ServiceStatus.disposed,
    ]));
  });
});
```

### Mock Implementation Strategy

```dart
// test/helpers/mocks/mock_core_services.dart

class MockTabManager extends Mock implements ITabManager {
  final _tabEvents = StreamController<TabEvent>.broadcast();
  final _tabs = <TabModel>[];
  TabModel? _activeTab;
  
  @override
  Stream<TabEvent> get tabEvents => _tabEvents.stream;
  
  @override
  List<TabModel> get tabs => List.unmodifiable(_tabs);
  
  @override
  TabModel? get activeTab => _activeTab;
  
  @override
  Future<TabModel> createTab({
    required String title,
    required String contentType,
    Map<String, dynamic>? metadata,
  }) async {
    final tab = TabModel(
      id: 'tab-${_tabs.length + 1}',
      title: title,
      contentType: contentType,
      metadata: metadata ?? {},
    );
    _tabs.add(tab);
    _tabEvents.add(TabEvent(type: TabEventType.created, tab: tab));
    return tab;
  }
}
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: All core service interfaces defined with complete contracts
- [ ] **FAC002**: Lifecycle interfaces support initialization and disposal
- [ ] **FAC003**: Stream-based state change notifications implemented
- [ ] **FAC004**: Type-safe generic patterns where applicable
- [ ] **FAC005**: Error handling contracts defined for all operations

### Quality Acceptance Criteria

- [ ] **QAC001**: 100% test coverage of interface contracts
- [ ] **QAC002**: All interfaces have mock implementations
- [ ] **QAC003**: Complete API documentation with usage examples
- [ ] **QAC004**: Consistent patterns across all interfaces
- [ ] **QAC005**: Integration with Service Locator validated

### Performance Criteria

- [ ] Interface method calls: <1ms overhead
- [ ] Stream event propagation: <5ms
- [ ] Mock service creation: <10ms

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Interface design changes | High | Medium | Extensive test coverage, iterative design |
| Breaking changes during development | Medium | Low | Interface versioning, deprecation strategy |
| Inconsistent patterns | Medium | Medium | Design review, pattern documentation |

## Dependencies

### Technical Dependencies
- P1T001: Service Locator (for registration)
- Flutter SDK
- Mockito for testing

### Knowledge Dependencies
- VSCode service architecture patterns
- Flutter state management patterns
- Stream-based reactive programming

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 2h | High |
| Test Design | 3h | High |
| TDD Implementation | 8h | Medium |
| Integration Testing | 2h | High |
| Documentation | 1h | High |
| **Total** | **16h** | **Medium** |

## Success Metrics

- All service interfaces implemented with tests
- Mock implementations enable unit testing
- Zero breaking changes after initial release
- Developer satisfaction with interface design
- <1 day to implement new service using interfaces

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft