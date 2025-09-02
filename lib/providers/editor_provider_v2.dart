import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/models/tab_model.dart';
import '../core/services/app_initializer.dart';
import '../core/content/content_provider.dart';
import '../core/events/event_bus.dart';
import '../providers/welcome_content_provider.dart';
import '../providers/html_content_provider.dart';
import '../providers/terminal_content_provider.dart';

/// Enhanced editor state that works with content providers
class EditorStateV2 {
  final List<EditorPaneV2> panes;
  final String activePaneId;
  final Axis splitDirection;

  const EditorStateV2({
    required this.panes,
    required this.activePaneId,
    this.splitDirection = Axis.horizontal,
  });

  EditorStateV2 copyWith({
    List<EditorPaneV2>? panes,
    String? activePaneId,
    Axis? splitDirection,
  }) {
    return EditorStateV2(
      panes: panes ?? this.panes,
      activePaneId: activePaneId ?? this.activePaneId,
      splitDirection: splitDirection ?? this.splitDirection,
    );
  }
}

/// Enhanced editor pane that uses TabModel
class EditorPaneV2 {
  final String id;
  final List<TabModel> tabs;
  final String? activeTabId;

  const EditorPaneV2({
    required this.id,
    required this.tabs,
    this.activeTabId,
  });

  EditorPaneV2 copyWith({
    String? id,
    List<TabModel>? tabs,
    String? activeTabId,
  }) {
    return EditorPaneV2(
      id: id ?? this.id,
      tabs: tabs ?? this.tabs,
      activeTabId: activeTabId ?? this.activeTabId,
    );
  }
}

/// Enhanced editor provider that integrates with content providers
class EditorNotifierV2 extends StateNotifier<EditorStateV2> {
  final AppInitializer _appInitializer;
  late final EventBus _eventBus;
  
  EditorNotifierV2() 
      : _appInitializer = AppInitializer.instance,
        super(EditorStateV2(
          panes: [
            EditorPaneV2(
              id: 'main',
              tabs: [],
              activeTabId: null,
            ),
          ],
          activePaneId: 'main',
        )) {
    _initialize();
  }

  void _initialize() {
    // Get event bus if initialized
    if (_appInitializer.isInitialized) {
      _eventBus = _appInitializer.eventBus;
      _subscribeToEvents();
    }
    
    // Create initial welcome tab
    _createWelcomeTab();
  }
  
  void _subscribeToEvents() {
    // Subscribe to tab-related events
    _eventBus.on<NewTerminalTabRequestedEvent>().listen((_) {
      createTerminalTab();
    });
    
    _eventBus.on<NewHtmlTabRequestedEvent>().listen((_) {
      createHtmlTab();
    });
    
    _eventBus.on<CloseTabRequestedEvent>().listen((event) {
      if (event.tabId != null) {
        closeTab(state.activePaneId, event.tabId!);
      }
    });
  }
  
  /// Creates the initial welcome tab
  void _createWelcomeTab() async {
    if (!_appInitializer.isInitialized) return;
    
    final welcomeProvider = _appInitializer.pluginManager
        .getPlugin('welcome-provider') as ContentProvider?;
    
    if (welcomeProvider != null) {
      final tab = TabModel(
        id: 'welcome-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Welcome',
        contentType: 'welcome',
      );
      
      addTab(paneId: 'main', tab: tab);
    }
  }
  
  /// Creates a new terminal tab
  void createTerminalTab() async {
    if (!_appInitializer.isInitialized) return;
    
    final terminalProvider = _appInitializer.serviceLocator
        .get<TerminalContentProvider>();
    
    final tab = await terminalProvider.createNewTerminalTab();
    addTab(paneId: state.activePaneId, tab: tab);
  }
  
  /// Creates a new HTML viewer tab
  void createHtmlTab() async {
    if (!_appInitializer.isInitialized) return;
    
    final htmlProvider = _appInitializer.serviceLocator
        .get<HtmlContentProvider>();
    
    final tab = TabModel(
      id: 'html-${DateTime.now().millisecondsSinceEpoch}',
      title: 'New HTML',
      contentType: 'html',
    );
    
    addTab(paneId: state.activePaneId, tab: tab);
  }
  
  /// Opens a file in a new tab
  void openFile(String filePath) async {
    if (!_appInitializer.isInitialized) return;
    
    // Find appropriate content provider for the file
    final provider = _appInitializer.pluginManager
        .getProviderForFile(filePath);
    
    if (provider != null) {
      final tab = await provider.createTabForFile(filePath);
      addTab(paneId: state.activePaneId, tab: tab);
    }
  }
  
  /// Adds a tab to a pane
  void addTab({required String paneId, required TabModel tab}) {
    state = state.copyWith(
      panes: state.panes.map((pane) {
        if (pane.id == paneId) {
          return pane.copyWith(
            tabs: [...pane.tabs, tab],
            activeTabId: tab.id,
          );
        }
        return pane;
      }).toList(),
    );
  }
  
  /// Sets the active tab in a pane
  void setActiveTab(String paneId, String tabId) {
    state = state.copyWith(
      panes: state.panes.map((pane) {
        if (pane.id == paneId) {
          return pane.copyWith(activeTabId: tabId);
        }
        return pane;
      }).toList(),
    );
  }
  
  /// Closes a tab in a pane
  void closeTab(String paneId, String tabId) {
    state = state.copyWith(
      panes: state.panes.map((pane) {
        if (pane.id == paneId) {
          final newTabs = pane.tabs.where((tab) => tab.id != tabId).toList();
          String? newActiveId = pane.activeTabId;
          
          // If we closed the active tab, select another
          if (pane.activeTabId == tabId && newTabs.isNotEmpty) {
            newActiveId = newTabs.last.id;
          } else if (newTabs.isEmpty) {
            newActiveId = null;
          }
          
          return pane.copyWith(
            tabs: newTabs,
            activeTabId: newActiveId,
          );
        }
        return pane;
      }).toList(),
    );
  }
  
  /// Splits the current pane
  void splitPane(String paneId, Axis direction) {
    final newPaneId = 'pane-${DateTime.now().millisecondsSinceEpoch}';
    
    state = state.copyWith(
      panes: [
        ...state.panes,
        EditorPaneV2(
          id: newPaneId,
          tabs: [],
          activeTabId: null,
        ),
      ],
      splitDirection: direction,
    );
  }
  
  /// Closes a pane
  void closePane(String paneId) {
    if (state.panes.length <= 1) return; // Keep at least one pane
    
    state = state.copyWith(
      panes: state.panes.where((pane) => pane.id != paneId).toList(),
    );
  }
  
  @override
  void dispose() {
    // Clean up subscriptions if needed
    super.dispose();
  }
}

/// Provider for the enhanced editor state
final editorProviderV2 = StateNotifierProvider<EditorNotifierV2, EditorStateV2>(
  (ref) => EditorNotifierV2(),
);