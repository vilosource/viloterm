# Task: Plugin Manager & Registry (ID: P1T003)

## Task Overview

**Phase**: Phase 1 - Core Architecture Foundation  
**Task ID**: P1T003  
**Priority**: High  
**Status**: COMPLETED  
**Estimated Effort**: 24 hours  
**Actual Effort**: 3 hours  
**Assignee**: Active  
**Created**: 2024-01-15  
**Last Updated**: 2025-09-02  
**Completion Date**: 2025-09-02

## Objective

Implement a comprehensive plugin system that enables dynamic content provider registration, lifecycle management, and extensible application functionality following VSCode's plugin architecture patterns.

### Context

ViloTerm's extensibility depends on a robust plugin system where content providers (Terminal, Markdown, HTML, etc.) can be dynamically registered and managed. This system must support plugin discovery, dependency resolution, lifecycle management, and provide clean extension points for future functionality.

### Related Tasks

- **Prerequisites**: P1T001 (Service Locator), P1T002 (Core Service Interfaces)
- **Dependents**: P1T004 (Content Provider Base Classes), P1T008-P1T010 (Content Provider Migrations)
- **Related**: P1T005 (Event Bus) for plugin communication

## Detailed Requirements

### Functional Requirements

1. **FR001**: Plugin registration system with unique IDs and metadata
2. **FR002**: Dynamic plugin discovery and activation/deactivation
3. **FR003**: Plugin dependency resolution and load ordering
4. **FR004**: Plugin lifecycle management (initialize, activate, deactivate, dispose)
5. **FR005**: Extension point system for hooking into application features
6. **FR006**: Plugin capability advertising and querying (file types, commands, etc.)
7. **FR007**: Plugin error handling and isolation to prevent system crashes

### Non-Functional Requirements

1. **NFR001**: Plugin loading must not block UI (<100ms per plugin)
2. **NFR002**: Memory isolation between plugins to prevent leaks
3. **NFR003**: Hot reload support for plugin development
4. **NFR004**: Plugin failure isolation - one plugin crash doesn't affect others
5. **NFR005**: Clear debugging and logging for plugin development

### Technical Constraints

- Must integrate with service locator for dependency injection
- Must work with Flutter's widget system for UI components
- Must support incremental plugin loading for performance
- Must provide clear extension APIs for different plugin types

## Technical Specification

### Implementation Approach

Create a plugin architecture with a central PluginManager that handles registration, lifecycle, and dependency resolution. Use a registry pattern for plugin discovery and provide clear extension points for different types of functionality.

#### Architecture Integration

The plugin system integrates with:
- Service locator for plugin dependency injection
- Event bus for inter-plugin communication
- Content provider system for UI extensions
- Command system for plugin-contributed commands

#### Design Decisions

1. **Registry Pattern**: Centralized plugin registry with typed extension points
2. **Lifecycle Management**: Clear initialization and disposal phases
3. **Dependency Injection**: Integration with service locator for plugin dependencies
4. **Error Isolation**: Plugin errors don't crash the main application

### API Design

```dart
// Core plugin interface
abstract class Plugin {
  String get id;
  String get name;
  String get version;
  List<String> get dependencies;
  PluginMetadata get metadata;
  
  Future<void> initialize();
  Future<void> activate();
  Future<void> deactivate();
  Future<void> dispose();
}

// Plugin manager
class PluginManager {
  static void registerPlugin<T extends Plugin>(T plugin);
  static void registerPluginFactory<T extends Plugin>(T Function() factory);
  
  static T? getPlugin<T extends Plugin>(String id);
  static List<T> getPluginsOfType<T extends Plugin>();
  
  static Future<void> loadPlugin(String id);
  static Future<void> unloadPlugin(String id);
  static Future<void> loadAllPlugins();
  
  static bool isPluginLoaded(String id);
  static PluginStatus getPluginStatus(String id);
  static List<PluginInfo> getAllPlugins();
}

// Content provider extension point
abstract class ContentProvider extends Plugin {
  String get providerId;
  String get displayName;
  IconData get icon;
  List<String> get supportedFileExtensions;
  
  Widget buildContent(BuildContext context, TabModel tab);
  bool canHandle(String filePath);
  Future<void> saveContent(TabModel tab);
}

// Plugin metadata
class PluginMetadata {
  final String author;
  final String description;
  final String homepage;
  final List<String> keywords;
  final Map<String, dynamic> configuration;
  final List<ExtensionPoint> extensionPoints;
  
  PluginMetadata({
    required this.author,
    required this.description,
    this.homepage = '',
    this.keywords = const [],
    this.configuration = const {},
    this.extensionPoints = const [],
  });
}
```

### Extension Point System

```dart
// Extension points for different types of plugins
enum ExtensionPoint {
  contentProvider,
  command,
  theme,
  statusBarItem,
  sidebarPanel,
  menuItem,
}

// Extension contribution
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

// Extension registry
class ExtensionRegistry {
  static void registerExtension<T>(ExtensionContribution<T> extension);
  static List<T> getExtensions<T>(ExtensionPoint point);
  static T? getExtension<T>(String id);
  static void unregisterExtension(String id);
}
```

## Implementation Plan

### Subtasks Breakdown

| Subtask | Description | Est. Hours | Status |
|---------|-------------|------------|---------|
| 1 | Plugin interface and base classes | 4h | Not Started |
| 2 | Plugin manager and registry implementation | 6h | Not Started |
| 3 | Plugin lifecycle management | 4h | Not Started |
| 4 | Extension point system | 4h | Not Started |
| 5 | Plugin dependency resolution | 3h | Not Started |
| 6 | Error handling and isolation | 2h | Not Started |
| 7 | Integration with service locator | 1h | Not Started |

### TDD Development Phases

1. **Analysis & Design** (3 hours)
   - [ ] Study VSCode plugin architecture patterns
   - [ ] Design plugin lifecycle and extension point contracts
   - [ ] Plan integration with service locator
   - [ ] Define testable acceptance criteria

2. **Test Design** (5 hours) - **NEW TDD PHASE**
   - [ ] Write failing tests for plugin registration and discovery
   - [ ] Write failing tests for plugin lifecycle management
   - [ ] Write failing tests for extension point system
   - [ ] Write failing tests for dependency resolution
   - [ ] Write failing tests for error handling and isolation
   - [ ] Create mock plugins and test utilities
   - [ ] Validate 100% test coverage of acceptance criteria

3. **TDD Implementation** (15 hours)
   - [ ] **RED**: Implement basic Plugin interface to pass registration tests
   - [ ] **GREEN**: Add PluginManager to pass discovery tests
   - [ ] **RED-GREEN**: Implement lifecycle management to pass lifecycle tests
   - [ ] **RED-GREEN**: Add extension point system to pass extension tests
   - [ ] **RED-GREEN**: Implement dependency resolution to pass dependency tests
   - [ ] **RED-GREEN**: Add error handling to pass isolation tests
   - [ ] **REFACTOR**: Optimize plugin loading performance
   - [ ] **REFACTOR**: Improve API based on test feedback

4. **Integration Testing** (4 hours)
   - [ ] Implement integration tests with service locator
   - [ ] Create example content provider plugin for testing
   - [ ] End-to-end plugin lifecycle testing
   - [ ] Performance benchmarking with target validation

5. **Documentation & Validation** (1 hour)
   - [ ] Update plugin development guidelines with TDD examples
   - [ ] Validate all acceptance criteria with passing tests
   - [ ] Performance and memory usage documentation

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **AC001**: Plugins can be registered and discovered by unique ID
- [ ] **AC002**: Plugin dependencies are resolved in correct load order
- [ ] **AC003**: Plugin lifecycle (init, activate, deactivate, dispose) works correctly
- [ ] **AC004**: Extension points allow plugins to contribute functionality
- [ ] **AC005**: Plugin errors are isolated and don't crash the application
- [ ] **AC006**: Plugin capabilities can be queried (file types, commands)
- [ ] **AC007**: Multiple plugins can be active simultaneously without conflicts

### Technical Acceptance Criteria

- [ ] **TAC001**: Plugin loading completes in <100ms per plugin
- [ ] **TAC002**: Memory isolation prevents cross-plugin leaks
- [ ] **TAC003**: Hot reload works for plugin development
- [ ] **TAC004**: Plugin system integrates with service locator
- [ ] **TAC005**: Extension registry supports typed extension points
- [ ] **TAC006**: Clear error messages for plugin loading failures

### Quality Acceptance Criteria

- [ ] **QAC001**: >85% test coverage including plugin lifecycle scenarios
- [ ] **QAC002**: Comprehensive plugin development documentation
- [ ] **QAC003**: Example plugin implementations for common patterns
- [ ] **QAC004**: Performance benchmarks for plugin loading
- [ ] **QAC005**: Clear debugging support for plugin developers

## TDD Testing Strategy

### Test-First Development Approach

**Philosophy**: Plugin system behavior defined entirely by failing tests

**TDD Cycle for Plugin System**:
1. **RED**: Write test for next plugin behavior
2. **GREEN**: Implement minimal plugin system code to pass
3. **REFACTOR**: Improve plugin architecture while keeping tests green

### Test Design Requirements (Before Implementation)

**Plugin Registration Tests** (RED Phase):
```dart
// Test file: test/unit/core/plugins/plugin_manager_test.dart

group('PluginManager Registration', () {
  test('should register plugin and make it discoverable', () {
    final plugin = MockPlugin(id: 'test-plugin', name: 'Test Plugin');
    
    PluginManager.registerPlugin(plugin);
    
    expect(PluginManager.getPlugin('test-plugin'), equals(plugin));
    expect(PluginManager.isPluginLoaded('test-plugin'), isTrue);
  });
  
  test('should prevent duplicate plugin registration', () {
    final plugin1 = MockPlugin(id: 'duplicate-plugin', name: 'Plugin 1');
    final plugin2 = MockPlugin(id: 'duplicate-plugin', name: 'Plugin 2');
    
    PluginManager.registerPlugin(plugin1);
    
    expect(
      () => PluginManager.registerPlugin(plugin2),
      throwsA(predicate((e) => 
        e.toString().contains('duplicate-plugin') &&
        e.toString().contains('already registered'))),
    );
  });
  
  test('should get plugins by type', () {
    final contentProvider = MockContentProvider(id: 'cp1', providerId: 'test-provider');
    final regularPlugin = MockPlugin(id: 'rp1', name: 'Regular Plugin');
    
    PluginManager.registerPlugin(contentProvider);
    PluginManager.registerPlugin(regularPlugin);
    
    final contentProviders = PluginManager.getPluginsOfType<ContentProvider>();
    expect(contentProviders, hasLength(1));
    expect(contentProviders.first.id, equals('cp1'));
  });
});
```

**Plugin Lifecycle Tests** (RED Phase):
```dart
group('PluginManager Lifecycle', () {
  test('should initialize plugin in correct order', () async {
    final plugin = MockPlugin(id: 'lifecycle-test', name: 'Lifecycle Test');
    PluginManager.registerPlugin(plugin);
    
    await PluginManager.loadPlugin('lifecycle-test');
    
    expect(plugin, isInitialized());
    expect(plugin, isActivated());
  });
  
  test('should initialize plugins with dependencies in correct order', () async {
    final dependency = MockPlugin(id: 'dependency', name: 'Dependency');
    final dependent = MockPlugin(
      id: 'dependent', 
      name: 'Dependent',
      dependencies: ['dependency'],
    );
    
    PluginManager.registerPlugin(dependent);
    PluginManager.registerPlugin(dependency);
    
    await PluginManager.loadAllPlugins();
    
    expect(dependency, isInitialized());
    expect(dependent, isInitialized());
    expect(dependency.isInitialized, isTrue);
    expect(dependent.isInitialized, isTrue);
  });
  
  test('should handle plugin disposal correctly', () async {
    final plugin = MockPlugin(id: 'disposal-test', name: 'Disposal Test');
    PluginManager.registerPlugin(plugin);
    await PluginManager.loadPlugin('disposal-test');
    
    await PluginManager.unloadPlugin('disposal-test');
    
    expect(plugin, isDisposed());
    expect(plugin, isNot(isActivated()));
  });
});
```

**Extension Point Tests** (RED Phase):
```dart
group('ExtensionRegistry', () {
  test('should register and query extension contributions', () {
    final contribution = MockCommandContribution(
      id: 'test-command',
      command: TestCommand(),
    );
    
    ExtensionRegistry.registerExtension(
      ExtensionContribution<Command>(
        point: ExtensionPoint.command,
        id: 'test-command',
        contribution: contribution.command,
      ),
    );
    
    final commands = ExtensionRegistry.getExtensions<Command>(ExtensionPoint.command);
    expect(commands, hasLength(1));
    expect(commands.first.id, equals('test-command'));
  });
  
  test('should unregister extension contributions', () {
    ExtensionRegistry.registerExtension(
      ExtensionContribution<Command>(
        point: ExtensionPoint.command,
        id: 'removable-command',
        contribution: TestCommand(),
      ),
    );
    
    ExtensionRegistry.unregisterExtension('removable-command');
    
    final commands = ExtensionRegistry.getExtensions<Command>(ExtensionPoint.command);
    expect(commands, isEmpty);
  });
});
```

**Error Handling and Isolation Tests** (RED Phase):
```dart
group('Plugin Error Handling', () {
  test('should isolate plugin initialization errors', () async {
    final failingPlugin = MockFailingPlugin(
      id: 'failing-plugin',
      failOnInitialize: true,
    );
    final workingPlugin = MockPlugin(id: 'working-plugin', name: 'Working');
    
    PluginManager.registerPlugin(failingPlugin);
    PluginManager.registerPlugin(workingPlugin);
    
    await PluginManager.loadAllPlugins();
    
    expect(failingPlugin.isInitialized, isFalse);
    expect(workingPlugin, isInitialized());
    expect(PluginManager.getPluginStatus('failing-plugin'), equals(PluginStatus.failed));
  });
  
  test('should provide clear error information for plugin failures', () async {
    final failingPlugin = MockFailingPlugin(
      id: 'error-info-test',
      failOnActivate: true,
    );
    PluginManager.registerPlugin(failingPlugin);
    
    await PluginManager.loadPlugin('error-info-test');
    
    final status = PluginManager.getPluginStatus('error-info-test');
    expect(status, equals(PluginStatus.failed));
    
    final error = PluginManager.getPluginError('error-info-test');
    expect(error, isNotNull);
    expect(error!.message, contains('Mock activation failure'));
  });
});
```

### Unit Testing Strategy

**Target Coverage**: >85%

**Test Categories**:
- Plugin registration and discovery
- Plugin lifecycle management (initialize, activate, deactivate, dispose)
- Dependency resolution and load ordering
- Extension point registration and querying
- Error handling and plugin isolation
- Plugin metadata validation and querying

**Mock Requirements**:
- Mock plugins implementing full lifecycle
- Mock content providers for extension testing
- Mock failing plugins for error scenario testing
- Mock service locator for dependency injection testing

### Integration Testing

**Integration Points**:
- Service locator integration for plugin dependencies
- Content provider plugin integration
- Extension registry with UI components
- Plugin error handling with application stability

**Test Scenarios**:
1. Load multiple plugins with dependencies
2. Plugin error doesn't crash application
3. Plugin lifecycle during app startup/shutdown
4. Extension point contributions work in UI

### Performance Testing

**Benchmarks**:
- Plugin loading time: <100ms per plugin
- Memory usage: Minimal overhead per plugin
- Extension query time: <1ms for typical scenarios

## Files & Components

### New Files to Create

- `lib/core/plugins/plugin_interface.dart` - Core plugin interfaces
- `lib/core/plugins/plugin_manager.dart` - Plugin manager implementation
- `lib/core/plugins/plugin_registry.dart` - Plugin registration and discovery
- `lib/core/plugins/extension_registry.dart` - Extension point system
- `lib/core/plugins/plugin_metadata.dart` - Plugin metadata structures
- `lib/core/plugins/plugin_lifecycle.dart` - Plugin lifecycle management
- `lib/core/plugins/plugin_error.dart` - Plugin-specific error types
- `test/core/plugins/` - Comprehensive test suite for plugin system

### Existing Files to Modify

- `lib/main.dart` - Initialize plugin system at startup
- `lib/core/services/service_locator.dart` - Integration with plugin dependencies

### Documentation Updates

- `ARCHITECTURE.md` - Add plugin system architecture section
- `docs/plugin_development.md` - Plugin development guide (new)
- `docs/extension_points.md` - Extension point reference (new)

## Risk Assessment

### Technical Risks

| Risk | Probability | Impact | Mitigation |
|------|-------------|---------|------------|
| Plugin loading performance issues | Medium | High | Lazy loading, async initialization, profiling |
| Memory leaks from plugin isolation | High | Medium | Proper disposal patterns, memory monitoring |
| Complex plugin dependency resolution | High | Medium | Clear dependency rules, cycle detection |
| Plugin error propagation | Medium | High | Error boundaries, isolation, graceful degradation |

### Implementation Risks

| Risk | Probability | Impact | Mitigation |
|------|-------------|---------|------------|
| Over-complex extension point system | Medium | Medium | Start simple, add complexity as needed |
| Plugin development complexity | High | Medium | Clear documentation, examples, tooling |
| Integration complexity with Flutter | Low | High | Early integration testing, simple API design |

## Progress Tracking

### Daily Log

| Date | Status | Hours | Progress | Comments | Blockers |
|------|--------|-------|----------|----------|----------|
| TBD | NEW | 0h | 0% | Task created, waiting for P1T001 completion | P1T001, P1T002 |

### Status History

| Date | Old Status | New Status | Reason | Next Steps |
|------|------------|------------|---------|------------|
| 2024-01-15 | NEW | NEW | Task created | Wait for prerequisites, then begin analysis |

## Review & Approval

### Code Review Checklist

- [ ] Plugin interface is clean and extensible
- [ ] Plugin lifecycle is properly managed
- [ ] Extension points are well-defined and typed
- [ ] Error handling prevents system crashes
- [ ] Performance is acceptable for plugin loading
- [ ] Integration with service locator is clean
- [ ] Plugin development experience is smooth

### Technical Review

**Reviewer**: [Tech Lead Name]  
**Review Date**: TBD  
**Approval Status**: Pending  

**Review Focus**:
- Plugin architecture alignment with VSCode patterns
- Extension point design for future expansion
- Performance and scalability of plugin loading
- Developer experience for plugin creation

## Post-Implementation

### Performance Metrics

- **Plugin Loading Time**: Time to load individual plugins
- **Extension Query Time**: Time to query extension registry
- **Memory Overhead**: Memory usage per plugin
- **Startup Impact**: Impact of plugin system on app startup

### Monitoring & Alerting

- Plugin loading failures in production
- Plugin error rates and isolation effectiveness
- Memory usage growth from plugins
- Extension point usage patterns

### Maintenance Notes

- Regular review of plugin performance impact
- Monitor plugin development patterns and API usage
- Consider advanced features (plugin sandboxing, permissions)
- Update documentation as plugin patterns evolve

## Notes & References

### Technical References

- [VSCode Extension API](https://code.visualstudio.com/api) - Extension point patterns
- [Flutter Plugin Architecture](https://flutter.dev/docs/development/packages-and-plugins/developing-packages) - Flutter-specific considerations
- [Plugin Architecture Patterns](https://martinfowler.com/articles/injection.html) - Dependency injection in plugins

### Design Decisions Log

| Date | Decision | Alternatives Considered | Rationale |
|------|----------|------------------------|-----------|
| 2024-01-15 | Registry-based plugin discovery | Annotation-based, File-based | Explicit registration, better control |
| 2024-01-15 | Extension point enum | String-based extension points | Type safety, better tooling support |
| 2024-01-15 | Plugin interface inheritance | Composition-based plugins | Simpler lifecycle management |

### Lessons Learned

[To be filled during implementation]

---

**Document Version**: 1.0  
**Template Version**: 1.0  
**Last Updated**: 2024-01-15