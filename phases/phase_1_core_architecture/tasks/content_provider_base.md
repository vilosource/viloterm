# P1T004: Content Provider Base Classes

## Task Overview

**Task ID**: P1T004  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T003 (Plugin Manager & Registry)  
**Estimated Hours**: 18 hours  
**Actual Hours**: 2 hours  
**Priority**: Critical  
**Status**: COMPLETED  
**Completion Date**: 2025-09-02

## Objective

Design and implement the base classes and interfaces for content providers, establishing the foundation for displaying different content types (terminal, HTML, markdown, etc.) within the tabbed interface.

## Architecture Alignment

This task directly supports the extensible content system by:
- Providing abstract base classes for all content providers
- Establishing the plugin extension point for new content types
- Enabling consistent content lifecycle management
- Supporting the VSCode-like content model

## Requirements

### Functional Requirements

1. **ContentProvider Abstract Base Class**
   - Content rendering interface
   - Tab lifecycle management
   - State persistence and restoration
   - Content type registration

2. **Content Lifecycle Management**
   - Creation and initialization
   - Activation and deactivation
   - State saving and restoration
   - Disposal and cleanup

3. **Content Capabilities**
   - File association handling
   - Content editing capabilities
   - Search and replace support
   - Context menu contributions

4. **Content Events**
   - Content changed notifications
   - Save state changes
   - Focus and blur events
   - Error reporting

### Non-Functional Requirements

- **Performance**: Content switching <100ms
- **Memory**: Efficient content state management
- **Extensibility**: Easy to create new providers
- **Testing**: Fully mockable for unit tests

## API Design

### Content Provider Base Classes

```dart
// lib/core/content/content_provider.dart
abstract class ContentProvider extends Plugin {
  // Provider identification
  String get providerId;
  String get displayName;
  IconData get icon;
  
  // File associations
  List<String> get supportedFileExtensions;
  List<String> get supportedMimeTypes;
  
  // Capabilities
  ContentCapabilities get capabilities;
  
  // Content lifecycle
  Widget buildContent(BuildContext context, TabModel tab);
  Future<void> saveContent(TabModel tab);
  Future<void> reloadContent(TabModel tab);
  
  // State management
  Future<Map<String, dynamic>> serializeState(TabModel tab);
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state);
  
  // File handling
  bool canHandle(String filePath);
  Future<TabModel> createTabForFile(String filePath);
  
  // Search support
  bool get supportsSearch => capabilities.search;
  Future<List<SearchResult>> search(TabModel tab, String query, SearchOptions options);
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options);
}

// lib/core/content/content_capabilities.dart
class ContentCapabilities {
  final bool editable;
  final bool searchable;
  final bool printable;
  final bool saveable;
  final bool reloadable;
  final bool hasContextMenu;
  final bool supportsSplitView;
  
  const ContentCapabilities({
    this.editable = false,
    this.searchable = false,
    this.printable = false,
    this.saveable = false,
    this.reloadable = false,
    this.hasContextMenu = false,
    this.supportsSplitView = false,
  });
}

// lib/core/content/content_controller.dart
abstract class ContentController<T> {
  final TabModel tab;
  final _stateChanges = StreamController<ContentState>.broadcast();
  final _contentChanges = StreamController<T>.broadcast();
  
  ContentController(this.tab);
  
  // State management
  ContentState get state;
  Stream<ContentState> get stateChanges => _stateChanges.stream;
  
  // Content access
  T get content;
  Stream<T> get contentChanges => _contentChanges.stream;
  
  // Lifecycle
  Future<void> initialize();
  Future<void> activate();
  Future<void> deactivate();
  Future<void> dispose();
  
  // Operations
  Future<void> save();
  Future<void> reload();
  Future<void> undo();
  Future<void> redo();
  
  // Validation
  bool get hasUnsavedChanges;
  bool get canSave;
  bool get canUndo;
  bool get canRedo;
}

// lib/core/content/stateful_content_provider.dart
abstract class StatefulContentProvider<T, C extends ContentController<T>> 
    extends ContentProvider {
  
  final Map<String, C> _controllers = {};
  
  // Controller management
  C createController(TabModel tab);
  C? getController(String tabId) => _controllers[tabId];
  
  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    final controller = _controllers.putIfAbsent(
      tab.id,
      () => createController(tab),
    );
    
    return buildContentWithController(context, tab, controller);
  }
  
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    C controller,
  );
  
  @override
  Future<void> saveContent(TabModel tab) async {
    final controller = getController(tab.id);
    if (controller != null && controller.canSave) {
      await controller.save();
    }
  }
  
  void disposeController(String tabId) {
    final controller = _controllers.remove(tabId);
    controller?.dispose();
  }
}
```

### Content Events and Models

```dart
// lib/core/content/models/content_state.dart
enum ContentStatus {
  loading,
  ready,
  error,
  saving,
  reloading,
}

class ContentState {
  final ContentStatus status;
  final bool hasUnsavedChanges;
  final String? errorMessage;
  final Map<String, dynamic> metadata;
  
  const ContentState({
    required this.status,
    this.hasUnsavedChanges = false,
    this.errorMessage,
    this.metadata = const {},
  });
}

// lib/core/content/models/search_models.dart
class SearchOptions {
  final bool caseSensitive;
  final bool wholeWord;
  final bool useRegex;
  final SearchScope scope;
  
  const SearchOptions({
    this.caseSensitive = false,
    this.wholeWord = false,
    this.useRegex = false,
    this.scope = SearchScope.currentFile,
  });
}

class SearchResult {
  final String filePath;
  final int line;
  final int column;
  final String matchedText;
  final String lineContent;
  
  const SearchResult({
    required this.filePath,
    required this.line,
    required this.column,
    required this.matchedText,
    required this.lineContent,
  });
}
```

## TDD Development Phases

### 1. **Analysis & Design** (2 hours)
   - [ ] Study VSCode's content provider model
   - [ ] Design content lifecycle patterns
   - [ ] Plan state management approach
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (4 hours) - **TDD Phase**
   - [ ] Write failing tests for ContentProvider base class
   - [ ] Write failing tests for ContentController lifecycle
   - [ ] Write failing tests for StatefulContentProvider
   - [ ] Write failing tests for content capabilities
   - [ ] Write failing tests for state serialization
   - [ ] Create mock content providers for testing
   - [ ] Validate 100% test coverage of base functionality

### 3. **TDD Implementation** (9 hours)
   - [ ] **RED**: Create ContentProvider base class structure
   - [ ] **GREEN**: Implement basic content lifecycle methods
   - [ ] **RED-GREEN**: Add ContentController with state management
   - [ ] **RED-GREEN**: Implement StatefulContentProvider pattern
   - [ ] **RED-GREEN**: Add search and replace capabilities
   - [ ] **REFACTOR**: Optimize state management patterns
   - [ ] **REFACTOR**: Improve API based on test feedback

### 4. **Integration Testing** (2 hours)
   - [ ] Test integration with Plugin system
   - [ ] Validate tab lifecycle management
   - [ ] Test state persistence and restoration
   - [ ] Performance benchmarking

### 5. **Documentation & Validation** (1 hour)
   - [ ] Create content provider development guide
   - [ ] Document state management patterns
   - [ ] Validate all acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/core/content/content_provider_test.dart

group('ContentProvider Base Class', () {
  late MockContentProvider provider;
  late TabModel testTab;
  
  setUp(() {
    provider = MockContentProvider();
    testTab = TabModel(
      id: 'tab-1',
      title: 'Test Tab',
      contentType: 'test',
    );
  });
  
  test('should identify supported file types', () {
    provider.supportedFileExtensions = ['.txt', '.log'];
    
    expect(provider.canHandle('test.txt'), isTrue);
    expect(provider.canHandle('debug.log'), isTrue);
    expect(provider.canHandle('image.png'), isFalse);
  });
  
  test('should create tab for supported file', () async {
    final tab = await provider.createTabForFile('/path/to/file.txt');
    
    expect(tab.title, equals('file.txt'));
    expect(tab.metadata['filePath'], equals('/path/to/file.txt'));
    expect(tab.contentType, equals(provider.providerId));
  });
  
  test('should serialize and restore state', () async {
    final originalState = {
      'scrollPosition': 100,
      'cursorPosition': {'line': 10, 'column': 5},
      'customData': 'test',
    };
    
    testTab.metadata['state'] = originalState;
    final serialized = await provider.serializeState(testTab);
    
    final newTab = TabModel(id: 'tab-2', title: 'New Tab', contentType: 'test');
    await provider.restoreState(newTab, serialized);
    
    expect(newTab.metadata['state'], equals(originalState));
  });
});

// test/unit/core/content/content_controller_test.dart

group('ContentController Lifecycle', () {
  late MockContentController controller;
  late TabModel tab;
  
  setUp(() {
    tab = TabModel(id: 'tab-1', title: 'Test', contentType: 'test');
    controller = MockContentController(tab);
  });
  
  test('should manage lifecycle states correctly', () async {
    final states = <ContentState>[];
    controller.stateChanges.listen(states.add);
    
    expect(controller.state.status, equals(ContentStatus.loading));
    
    await controller.initialize();
    expect(controller.state.status, equals(ContentStatus.ready));
    
    await controller.activate();
    expect(controller.isActive, isTrue);
    
    await controller.deactivate();
    expect(controller.isActive, isFalse);
    
    await controller.dispose();
    expect(controller.isDisposed, isTrue);
    
    expect(states.map((s) => s.status), equals([
      ContentStatus.loading,
      ContentStatus.ready,
    ]));
  });
  
  test('should track unsaved changes', () async {
    await controller.initialize();
    expect(controller.hasUnsavedChanges, isFalse);
    
    controller.markAsModified();
    expect(controller.hasUnsavedChanges, isTrue);
    expect(controller.canSave, isTrue);
    
    await controller.save();
    expect(controller.hasUnsavedChanges, isFalse);
  });
  
  test('should support undo/redo operations', () async {
    await controller.initialize();
    
    controller.performAction('action1');
    expect(controller.canUndo, isTrue);
    expect(controller.canRedo, isFalse);
    
    await controller.undo();
    expect(controller.canUndo, isFalse);
    expect(controller.canRedo, isTrue);
    
    await controller.redo();
    expect(controller.canUndo, isTrue);
    expect(controller.canRedo, isFalse);
  });
});

// test/unit/core/content/stateful_content_provider_test.dart

group('StatefulContentProvider', () {
  late MockStatefulContentProvider provider;
  
  setUp(() {
    provider = MockStatefulContentProvider();
  });
  
  test('should create and manage controllers per tab', () {
    final tab1 = TabModel(id: 'tab-1', title: 'Tab 1', contentType: 'test');
    final tab2 = TabModel(id: 'tab-2', title: 'Tab 2', contentType: 'test');
    
    final controller1 = provider.createController(tab1);
    final controller2 = provider.createController(tab2);
    
    expect(controller1, isNot(equals(controller2)));
    expect(provider.getController('tab-1'), equals(controller1));
    expect(provider.getController('tab-2'), equals(controller2));
  });
  
  test('should dispose controllers when tabs close', () {
    final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
    final controller = provider.createController(tab);
    
    expect(controller.isDisposed, isFalse);
    
    provider.disposeController('tab-1');
    
    expect(controller.isDisposed, isTrue);
    expect(provider.getController('tab-1'), isNull);
  });
  
  test('should handle save through controller', () async {
    final tab = TabModel(id: 'tab-1', title: 'Tab', contentType: 'test');
    final controller = provider.createController(tab);
    
    controller.markAsModified();
    expect(controller.hasUnsavedChanges, isTrue);
    
    await provider.saveContent(tab);
    
    expect(controller.hasUnsavedChanges, isFalse);
    expect(controller.saveCount, equals(1));
  });
});
```

### Performance Tests

```dart
// test/performance/content_provider_benchmark.dart

class ContentSwitchingBenchmark extends BenchmarkBase {
  ContentSwitchingBenchmark() : super('Content.switching');
  
  late MockContentProvider provider;
  late List<TabModel> tabs;
  
  @override
  void setup() {
    provider = MockContentProvider();
    tabs = List.generate(10, (i) => TabModel(
      id: 'tab-$i',
      title: 'Tab $i',
      contentType: 'test',
    ));
  }
  
  @override
  void run() {
    for (final tab in tabs) {
      provider.buildContent(MockBuildContext(), tab);
    }
  }
}
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: ContentProvider base class with complete lifecycle
- [ ] **FAC002**: ContentController manages state correctly
- [ ] **FAC003**: StatefulContentProvider handles multiple tabs
- [ ] **FAC004**: Content capabilities properly exposed
- [ ] **FAC005**: State serialization and restoration works

### Quality Acceptance Criteria

- [ ] **QAC001**: >85% test coverage of base classes
- [ ] **QAC002**: All abstract methods have default implementations or clear contracts
- [ ] **QAC003**: Complete documentation for provider developers
- [ ] **QAC004**: Performance benchmarks meet targets
- [ ] **QAC005**: Memory management prevents leaks

### Performance Criteria

- [ ] Content switching: <100ms
- [ ] State serialization: <50ms
- [ ] Controller creation: <10ms
- [ ] Memory per tab: <5MB overhead

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Complex state management | High | Medium | Clear patterns, extensive testing |
| Memory leaks from controllers | High | Low | Proper disposal, leak detection tests |
| Performance issues with many tabs | Medium | Medium | Lazy loading, controller pooling |

## Dependencies

### Technical Dependencies
- P1T003: Plugin Manager (base Plugin class)
- Flutter framework
- Stream controllers for state management

### Knowledge Dependencies
- VSCode content provider patterns
- Flutter widget lifecycle
- State management best practices

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 2h | High |
| Test Design | 4h | High |
| TDD Implementation | 9h | Medium |
| Integration Testing | 2h | High |
| Documentation | 1h | High |
| **Total** | **18h** | **Medium** |

## Success Metrics

- All content providers use base classes
- Zero memory leaks in production
- <1 day to implement new content provider
- Content switching meets performance targets
- Developer satisfaction with API design

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft