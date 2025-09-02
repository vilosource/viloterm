# P1T011: State Management Integration

## Task Overview

**Task ID**: P1T011  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T001-P1T010 (All core components)  
**Estimated Hours**: 14 hours  
**Priority**: High  
**Status**: NEW

## Objective

Integrate Riverpod state management throughout the application, establishing patterns for global state, reactive updates, and efficient state synchronization across all architectural components.

## Architecture Alignment

This task completes the architecture by:
- Providing reactive state management
- Enabling efficient UI updates
- Supporting plugin state isolation
- Facilitating testing through state providers

## Requirements

### Functional Requirements

1. **Global State Providers**
   - Application-wide settings
   - Theme and appearance state
   - Tab management state
   - Layout configuration state

2. **Service Integration**
   - Service locator provider bridge
   - Event bus integration
   - Command system state

3. **Content Provider State**
   - Per-tab state management
   - Content-specific providers
   - State persistence hooks

4. **Performance Optimization**
   - Selective rebuilds
   - State caching
   - Lazy loading patterns

### Non-Functional Requirements

- **Performance**: <16ms UI updates (60 FPS)
- **Memory**: Efficient state disposal
- **Testing**: Mockable providers
- **Developer Experience**: Clear patterns

## API Design

### Core State Providers

```dart
// lib/state/providers/app_providers.dart

// Application state provider
final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>((ref) {
  return AppStateNotifier(ref);
});

class AppStateNotifier extends StateNotifier<AppState> {
  final Ref _ref;
  
  AppStateNotifier(this._ref) : super(AppState.initial()) {
    _initializeServices();
  }
  
  void _initializeServices() async {
    state = state.copyWith(status: AppStatus.initializing);
    
    try {
      // Initialize core services
      await _ref.read(serviceLocatorProvider).initialize();
      await _ref.read(pluginManagerProvider).loadPlugins();
      
      state = state.copyWith(status: AppStatus.ready);
    } catch (e) {
      state = state.copyWith(
        status: AppStatus.error,
        error: e.toString(),
      );
    }
  }
  
  void updateConfiguration(Map<String, dynamic> config) {
    state = state.copyWith(configuration: config);
    _ref.read(configurationServiceProvider).updateConfiguration(config);
  }
}

// Tab management provider
final tabManagerProvider = StateNotifierProvider<TabManagerNotifier, TabManagerState>((ref) {
  final eventBus = ref.watch(eventBusProvider);
  return TabManagerNotifier(eventBus);
});

class TabManagerNotifier extends StateNotifier<TabManagerState> {
  final IEventBus _eventBus;
  
  TabManagerNotifier(this._eventBus) : super(TabManagerState.initial());
  
  Future<void> createTab({
    required String contentType,
    String? title,
    Map<String, dynamic>? metadata,
  }) async {
    final provider = _getContentProvider(contentType);
    final tab = TabModel(
      id: _generateTabId(),
      title: title ?? 'Untitled',
      contentType: contentType,
      metadata: metadata ?? {},
    );
    
    state = state.copyWith(
      tabs: [...state.tabs, tab],
      activeTabId: tab.id,
    );
    
    _eventBus.emit(TabCreatedEvent(tab));
  }
  
  void closeTab(String tabId) {
    final tabs = state.tabs.where((t) => t.id != tabId).toList();
    
    String? newActiveId;
    if (state.activeTabId == tabId && tabs.isNotEmpty) {
      newActiveId = tabs.last.id;
    }
    
    state = state.copyWith(
      tabs: tabs,
      activeTabId: newActiveId,
    );
    
    _eventBus.emit(TabClosedEvent(tabId));
  }
  
  void activateTab(String tabId) {
    if (state.tabs.any((t) => t.id == tabId)) {
      state = state.copyWith(activeTabId: tabId);
      _eventBus.emit(TabActivatedEvent(tabId));
    }
  }
}

// Layout state provider
final layoutProvider = StateNotifierProvider<LayoutNotifier, LayoutState>((ref) {
  return LayoutNotifier(ref);
});

class LayoutNotifier extends StateNotifier<LayoutState> {
  final Ref _ref;
  
  LayoutNotifier(this._ref) : super(LayoutState.defaultLayout());
  
  void splitPane({
    required String paneId,
    required SplitDirection direction,
    double ratio = 0.5,
  }) {
    final newPane = PaneModel(
      id: _generatePaneId(),
      direction: direction,
      ratio: ratio,
    );
    
    state = state.copyWith(
      panes: _insertPane(state.panes, paneId, newPane),
    );
  }
  
  void closePane(String paneId) {
    state = state.copyWith(
      panes: _removePane(state.panes, paneId),
    );
  }
  
  void resizePane(String paneId, double newRatio) {
    state = state.copyWith(
      panes: _updatePaneRatio(state.panes, paneId, newRatio),
    );
  }
}

// Theme provider
final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  final config = ref.watch(configurationProvider);
  return ThemeNotifier(config);
});

class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier(Configuration config) : super(ThemeState.fromConfig(config));
  
  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(mode: mode);
  }
  
  void setCustomTheme(ThemeData theme) {
    state = state.copyWith(customTheme: theme);
  }
  
  void setPrimaryColor(Color color) {
    state = state.copyWith(
      customTheme: state.customTheme?.copyWith(
        primarySwatch: MaterialColor(color.value, _generateSwatch(color)),
      ),
    );
  }
}
```

### Service Provider Integration

```dart
// lib/state/providers/service_providers.dart

// Service Locator provider
final serviceLocatorProvider = Provider<ServiceLocator>((ref) {
  return ServiceLocator.instance;
});

// Event Bus provider
final eventBusProvider = Provider<IEventBus>((ref) {
  return ref.watch(serviceLocatorProvider).get<IEventBus>();
});

// Command Manager provider
final commandManagerProvider = Provider<ICommandService>((ref) {
  return ref.watch(serviceLocatorProvider).get<ICommandService>();
});

// Configuration Service provider
final configurationServiceProvider = Provider<IConfigurationService>((ref) {
  return ref.watch(serviceLocatorProvider).get<IConfigurationService>();
});

// Plugin Manager provider
final pluginManagerProvider = Provider<PluginManager>((ref) {
  return ref.watch(serviceLocatorProvider).get<PluginManager>();
});

// Content Provider registry
final contentProvidersProvider = Provider<Map<String, ContentProvider>>((ref) {
  final pluginManager = ref.watch(pluginManagerProvider);
  return pluginManager.getPluginsOfType<ContentProvider>()
      .asMap()
      .map((_, provider) => MapEntry(provider.providerId, provider));
});

// Keyboard Manager provider
final keyboardManagerProvider = Provider<IKeyboardService>((ref) {
  return ref.watch(serviceLocatorProvider).get<IKeyboardService>();
});
```

### Content State Management

```dart
// lib/state/providers/content_providers.dart

// Per-tab content state
final tabContentStateProvider = StateNotifierProvider.family<
  ContentStateNotifier,
  ContentState,
  String
>((ref, tabId) {
  final tab = ref.watch(tabProvider(tabId));
  final provider = ref.watch(contentProviderForTab(tabId));
  
  return ContentStateNotifier(tab, provider);
});

class ContentStateNotifier extends StateNotifier<ContentState> {
  final TabModel tab;
  final ContentProvider provider;
  ContentController? _controller;
  
  ContentStateNotifier(this.tab, this.provider) 
      : super(ContentState(status: ContentStatus.loading)) {
    _initializeContent();
  }
  
  void _initializeContent() async {
    try {
      _controller = provider.createController(tab);
      await _controller!.initialize();
      
      _controller!.stateChanges.listen((newState) {
        state = newState;
      });
      
      state = ContentState(status: ContentStatus.ready);
    } catch (e) {
      state = ContentState(
        status: ContentStatus.error,
        errorMessage: e.toString(),
      );
    }
  }
  
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}

// Active tab content widget provider
final activeTabContentProvider = Provider<Widget?>((ref) {
  final tabManager = ref.watch(tabManagerProvider);
  final activeTabId = tabManager.activeTabId;
  
  if (activeTabId == null) return null;
  
  final tab = tabManager.tabs.firstWhere((t) => t.id == activeTabId);
  final provider = ref.watch(contentProviderForTab(activeTabId));
  
  return provider.buildContent(ref.context, tab);
});
```

### Performance Optimization Patterns

```dart
// lib/state/optimization/selective_rebuild.dart

// Selective tab list rebuild
final tabListProvider = Provider<List<TabModel>>((ref) {
  return ref.watch(tabManagerProvider.select((state) => state.tabs));
});

// Active tab only
final activeTabProvider = Provider<TabModel?>((ref) {
  final state = ref.watch(tabManagerProvider);
  if (state.activeTabId == null) return null;
  return state.tabs.firstWhereOrNull((t) => t.id == state.activeTabId);
});

// Cached computation example
final recentFilesProvider = Provider<List<RecentFile>>((ref) {
  return ref.watch(fileHistoryProvider)
      .where((file) => file.lastAccessed.isAfter(
        DateTime.now().subtract(Duration(days: 7))
      ))
      .take(10)
      .toList();
});

// Lazy loading pattern
final lazyContentProvider = FutureProvider.family<dynamic, String>((ref, contentId) async {
  // Only load when requested
  final loader = ref.watch(contentLoaderProvider);
  return await loader.loadContent(contentId);
});
```

## TDD Development Phases

### 1. **Analysis & Design** (2 hours)
   - [ ] Study Riverpod best practices
   - [ ] Design provider hierarchy
   - [ ] Plan state flow patterns
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (3 hours) - **TDD Phase**
   - [ ] Write failing tests for app state management
   - [ ] Write failing tests for tab state providers
   - [ ] Write failing tests for service integration
   - [ ] Write failing tests for content state
   - [ ] Write failing tests for performance patterns
   - [ ] Create mock providers for testing
   - [ ] Validate 100% test coverage

### 3. **TDD Implementation** (7 hours)
   - [ ] **RED**: Create provider structure
   - [ ] **GREEN**: Implement app state providers
   - [ ] **RED-GREEN**: Add tab management providers
   - [ ] **RED-GREEN**: Integrate service providers
   - [ ] **RED-GREEN**: Implement content state management
   - [ ] **REFACTOR**: Optimize rebuild patterns
   - [ ] **REFACTOR**: Improve state flow

### 4. **Integration Testing** (1.5 hours)
   - [ ] Test with all services integrated
   - [ ] UI update performance testing
   - [ ] Memory leak detection
   - [ ] State persistence testing

### 5. **Documentation & Validation** (0.5 hours)
   - [ ] Create state management guide
   - [ ] Document provider patterns
   - [ ] Validate acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/state/app_state_test.dart

group('AppStateNotifier', () {
  late ProviderContainer container;
  
  setUp(() {
    container = ProviderContainer();
  });
  
  tearDown(() {
    container.dispose();
  });
  
  test('should initialize app state', () async {
    final state = container.read(appStateProvider);
    
    expect(state.status, equals(AppStatus.initializing));
    
    // Wait for initialization
    await container.pump();
    
    final newState = container.read(appStateProvider);
    expect(newState.status, equals(AppStatus.ready));
  });
  
  test('should handle initialization errors', () async {
    // Mock service initialization failure
    container.updateOverrides([
      serviceLocatorProvider.overrideWithValue(
        MockServiceLocator(shouldFailInit: true),
      ),
    ]);
    
    await container.pump();
    
    final state = container.read(appStateProvider);
    expect(state.status, equals(AppStatus.error));
    expect(state.error, isNotNull);
  });
});

group('TabManagerNotifier', () {
  late ProviderContainer container;
  
  setUp(() {
    container = ProviderContainer();
  });
  
  test('should create and manage tabs', () async {
    final notifier = container.read(tabManagerProvider.notifier);
    
    await notifier.createTab(
      contentType: 'terminal',
      title: 'Terminal 1',
    );
    
    var state = container.read(tabManagerProvider);
    expect(state.tabs, hasLength(1));
    expect(state.activeTabId, equals(state.tabs.first.id));
    
    await notifier.createTab(
      contentType: 'welcome',
      title: 'Welcome',
    );
    
    state = container.read(tabManagerProvider);
    expect(state.tabs, hasLength(2));
    expect(state.activeTabId, equals(state.tabs.last.id));
  });
  
  test('should close tabs correctly', () {
    final notifier = container.read(tabManagerProvider.notifier);
    
    // Create multiple tabs
    notifier.createTab(contentType: 'terminal', title: 'Tab 1');
    notifier.createTab(contentType: 'terminal', title: 'Tab 2');
    notifier.createTab(contentType: 'terminal', title: 'Tab 3');
    
    var state = container.read(tabManagerProvider);
    expect(state.tabs, hasLength(3));
    
    // Close middle tab
    notifier.closeTab(state.tabs[1].id);
    
    state = container.read(tabManagerProvider);
    expect(state.tabs, hasLength(2));
    expect(state.tabs.map((t) => t.title), equals(['Tab 1', 'Tab 3']));
  });
});

group('Content State Management', () {
  late ProviderContainer container;
  
  setUp(() {
    container = ProviderContainer();
  });
  
  test('should manage per-tab content state', () async {
    final tab = TabModel(
      id: 'test-tab',
      title: 'Test',
      contentType: 'terminal',
    );
    
    final contentState = container.read(
      tabContentStateProvider(tab.id),
    );
    
    expect(contentState.status, equals(ContentStatus.loading));
    
    // Wait for initialization
    await container.pump();
    
    final newState = container.read(
      tabContentStateProvider(tab.id),
    );
    
    expect(newState.status, equals(ContentStatus.ready));
  });
  
  test('should dispose content state when tab closes', () {
    final tab = TabModel(
      id: 'disposable-tab',
      title: 'Disposable',
      contentType: 'terminal',
    );
    
    final notifier = container.read(
      tabContentStateProvider(tab.id).notifier,
    );
    
    expect(notifier.mounted, isTrue);
    
    container.dispose();
    
    expect(notifier.mounted, isFalse);
  });
});

group('Performance Optimization', () {
  late ProviderContainer container;
  
  setUp(() {
    container = ProviderContainer();
  });
  
  test('should rebuild selectively', () {
    var tabListBuilds = 0;
    var activeTabBuilds = 0;
    
    container.listen(
      tabListProvider,
      (_, __) => tabListBuilds++,
    );
    
    container.listen(
      activeTabProvider,
      (_, __) => activeTabBuilds++,
    );
    
    final notifier = container.read(tabManagerProvider.notifier);
    
    // Create tab - both should rebuild
    notifier.createTab(contentType: 'terminal', title: 'Tab 1');
    expect(tabListBuilds, equals(1));
    expect(activeTabBuilds, equals(1));
    
    // Activate same tab - only active should rebuild
    final tabId = container.read(tabManagerProvider).tabs.first.id;
    notifier.activateTab(tabId);
    expect(tabListBuilds, equals(1)); // No change
    expect(activeTabBuilds, equals(1)); // No change (same tab)
  });
});
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: All state managed through Riverpod
- [ ] **FAC002**: Service integration working
- [ ] **FAC003**: Per-tab state isolation
- [ ] **FAC004**: State persistence functional
- [ ] **FAC005**: Reactive updates working

### Quality Acceptance Criteria

- [ ] **QAC001**: >90% test coverage
- [ ] **QAC002**: No unnecessary rebuilds
- [ ] **QAC003**: Memory leaks prevented
- [ ] **QAC004**: Complete documentation
- [ ] **QAC005**: Clear patterns established

### Performance Criteria

- [ ] UI updates: <16ms (60 FPS)
- [ ] State initialization: <100ms
- [ ] Provider access: <1ms
- [ ] Memory per provider: <10KB

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Complex state dependencies | High | Medium | Clear provider hierarchy |
| Performance issues | Medium | Medium | Selective rebuild patterns |
| Memory leaks | High | Low | Proper disposal, testing |

## Dependencies

### Technical Dependencies
- All P1T001-P1T010 components
- Riverpod state management
- Flutter framework

### Knowledge Dependencies
- Riverpod best practices
- Reactive programming
- Performance optimization

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 2h | High |
| Test Design | 3h | High |
| TDD Implementation | 7h | Medium |
| Integration Testing | 1.5h | High |
| Documentation | 0.5h | High |
| **Total** | **14h** | **Medium** |

## Success Metrics

- All UI updates reactive
- <16ms frame rendering
- Zero state-related bugs
- Developer satisfaction with patterns
- Easy to test components

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft