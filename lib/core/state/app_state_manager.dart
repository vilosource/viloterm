import 'package:flutter/foundation.dart';
import '../services/service_locator.dart';
import '../events/event_bus.dart';
import '../events/event.dart';
import '../models/tab_model.dart';

/// Central state management for the application
/// 
/// This manager coordinates application-wide state and integrates with
/// the event bus for reactive updates. It follows the provider pattern
/// while maintaining compatibility with our plugin architecture.
class AppStateManager extends ChangeNotifier {
  final EventBus _eventBus;
  
  // Application state
  final List<TabModel> _tabs = [];
  String? _activeTabId;
  bool _isLoading = false;
  String? _lastError;
  
  // UI state
  bool _showSidebar = true;
  bool _showBottomPanel = true;
  double _sidebarWidth = 250.0;
  double _bottomPanelHeight = 200.0;
  
  // Theme state
  bool _isDarkMode = true;
  double _fontSize = 14.0;
  String _fontFamily = 'monospace';
  
  AppStateManager(this._eventBus) {
    _initializeEventListeners();
  }
  
  // Getters
  List<TabModel> get tabs => List.unmodifiable(_tabs);
  String? get activeTabId => _activeTabId;
  TabModel? get activeTab => _tabs.firstWhere(
    (tab) => tab.id == _activeTabId,
    orElse: () => TabModel(id: '', title: '', contentType: ''),
  );
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  bool get showSidebar => _showSidebar;
  bool get showBottomPanel => _showBottomPanel;
  double get sidebarWidth => _sidebarWidth;
  double get bottomPanelHeight => _bottomPanelHeight;
  bool get isDarkMode => _isDarkMode;
  double get fontSize => _fontSize;
  String get fontFamily => _fontFamily;
  
  // Tab management
  void addTab(TabModel tab) {
    _tabs.add(tab);
    _activeTabId = tab.id;
    notifyListeners();
    _eventBus.emit(TabAddedEvent(tab));
  }
  
  void removeTab(String tabId) {
    final index = _tabs.indexWhere((t) => t.id == tabId);
    if (index == -1) return;
    
    _tabs.removeAt(index);
    
    // Update active tab if needed
    if (_activeTabId == tabId) {
      if (_tabs.isNotEmpty) {
        _activeTabId = index > 0 ? _tabs[index - 1].id : _tabs[0].id;
      } else {
        _activeTabId = null;
      }
    }
    
    notifyListeners();
    _eventBus.emit(TabRemovedEvent(tabId));
  }
  
  void setActiveTab(String tabId) {
    if (_tabs.any((t) => t.id == tabId)) {
      _activeTabId = tabId;
      notifyListeners();
      _eventBus.emit(TabActivatedEvent(tabId));
    }
  }
  
  void updateTab(TabModel updatedTab) {
    final index = _tabs.indexWhere((t) => t.id == updatedTab.id);
    if (index != -1) {
      _tabs[index] = updatedTab;
      notifyListeners();
      _eventBus.emit(TabUpdatedEvent(updatedTab));
    }
  }
  
  // UI state management
  void toggleSidebar() {
    _showSidebar = !_showSidebar;
    notifyListeners();
    _eventBus.emit(UIStateChangedEvent('sidebar', _showSidebar));
  }
  
  void toggleBottomPanel() {
    _showBottomPanel = !_showBottomPanel;
    notifyListeners();
    _eventBus.emit(UIStateChangedEvent('bottomPanel', _showBottomPanel));
  }
  
  void setSidebarWidth(double width) {
    _sidebarWidth = width.clamp(150.0, 500.0);
    notifyListeners();
  }
  
  void setBottomPanelHeight(double height) {
    _bottomPanelHeight = height.clamp(100.0, 400.0);
    notifyListeners();
  }
  
  // Theme management
  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    _eventBus.emit(ThemeChangedEvent(_isDarkMode));
  }
  
  void setFontSize(double size) {
    _fontSize = size.clamp(10.0, 24.0);
    notifyListeners();
    _eventBus.emit(FontSizeChangedEvent(_fontSize));
  }
  
  void setFontFamily(String family) {
    _fontFamily = family;
    notifyListeners();
  }
  
  // Loading and error state
  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void setError(String? error) {
    _lastError = error;
    notifyListeners();
    if (error != null) {
      _eventBus.emit(ErrorEvent(error));
    }
  }
  
  void clearError() {
    _lastError = null;
    notifyListeners();
  }
  
  // Event listeners
  void _initializeEventListeners() {
    // Listen for external tab events
    _eventBus.subscribe<TabRequestEvent>((event) {
      if (event.action == 'add') {
        addTab(event.tab);
      } else if (event.action == 'remove') {
        removeTab(event.tab.id);
      }
    });
    
    // Listen for command events that affect state
    _eventBus.subscribe<CommandExecutedEvent>((event) {
      // Update state based on executed commands
      switch (event.commandId) {
        case 'view.toggleSidebar':
          toggleSidebar();
          break;
        case 'view.toggleBottomPanel':
          toggleBottomPanel();
          break;
        case 'theme.toggle':
          toggleTheme();
          break;
      }
    });
  }
  
  // State persistence
  Map<String, dynamic> toJson() {
    return {
      'tabs': _tabs.map((t) => t.toJson()).toList(),
      'activeTabId': _activeTabId,
      'showSidebar': _showSidebar,
      'showBottomPanel': _showBottomPanel,
      'sidebarWidth': _sidebarWidth,
      'bottomPanelHeight': _bottomPanelHeight,
      'isDarkMode': _isDarkMode,
      'fontSize': _fontSize,
      'fontFamily': _fontFamily,
    };
  }
  
  void fromJson(Map<String, dynamic> json) {
    _tabs.clear();
    _tabs.addAll(
      (json['tabs'] as List?)?.map((t) => TabModel.fromJson(t)).toList() ?? [],
    );
    _activeTabId = json['activeTabId'];
    _showSidebar = json['showSidebar'] ?? true;
    _showBottomPanel = json['showBottomPanel'] ?? true;
    _sidebarWidth = json['sidebarWidth'] ?? 250.0;
    _bottomPanelHeight = json['bottomPanelHeight'] ?? 200.0;
    _isDarkMode = json['isDarkMode'] ?? true;
    _fontSize = json['fontSize'] ?? 14.0;
    _fontFamily = json['fontFamily'] ?? 'monospace';
    notifyListeners();
  }
  
  @override
  void dispose() {
    // EventBus subscriptions are managed internally
    // No need to unsubscribe as the EventBus will be disposed
    super.dispose();
  }
}

// Events for state changes
class TabAddedEvent extends Event {
  final TabModel tab;
  TabAddedEvent(this.tab) : super();
}

class TabRemovedEvent extends Event {
  final String tabId;
  TabRemovedEvent(this.tabId) : super();
}

class TabActivatedEvent extends Event {
  final String tabId;
  TabActivatedEvent(this.tabId) : super();
}

class TabUpdatedEvent extends Event {
  final TabModel tab;
  TabUpdatedEvent(this.tab) : super();
}

class TabRequestEvent extends Event {
  final String action;
  final TabModel tab;
  TabRequestEvent(this.action, this.tab) : super();
}

class UIStateChangedEvent extends Event {
  final String component;
  final bool visible;
  UIStateChangedEvent(this.component, this.visible) : super();
}

class ThemeChangedEvent extends Event {
  final bool isDarkMode;
  ThemeChangedEvent(this.isDarkMode) : super();
}

class FontSizeChangedEvent extends Event {
  final double fontSize;
  FontSizeChangedEvent(this.fontSize) : super();
}

class ErrorEvent extends Event {
  final String message;
  ErrorEvent(this.message) : super();
}

class CommandExecutedEvent extends Event {
  final String commandId;
  final Map<String, dynamic>? parameters;
  CommandExecutedEvent(this.commandId, this.parameters) : super();
}