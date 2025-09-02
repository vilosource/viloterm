import 'dart:async';
import 'package:flutter/material.dart';
import 'package:viloterm/core/services/interfaces/tab_manager.dart';
import 'package:viloterm/core/services/interfaces/layout_service.dart';
import 'package:viloterm/core/services/interfaces/theme_service.dart';
import 'package:viloterm/core/services/interfaces/configuration_service.dart';
import 'package:viloterm/core/services/interfaces/lifecycle.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/models/layout_model.dart';

/// Mock implementation of ITabManager
class MockTabManager implements ITabManager {
  final _tabEvents = StreamController<TabEvent>.broadcast();
  final _tabs = <TabModel>[];
  TabModel? _activeTab;
  final _modifiedTabs = <String>{};
  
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
      metadata: metadata,
    );
    _tabs.add(tab);
    _activeTab = tab;
    _tabEvents.add(TabEvent(type: TabEventType.created, tab: tab));
    return tab;
  }
  
  @override
  Future<void> closeTab(String tabId) async {
    _tabs.removeWhere((t) => t.id == tabId);
    _modifiedTabs.remove(tabId);
    if (_activeTab?.id == tabId) {
      _activeTab = _tabs.isNotEmpty ? _tabs.last : null;
    }
    _tabEvents.add(TabEvent(type: TabEventType.closed, tabId: tabId));
  }
  
  @override
  Future<void> activateTab(String tabId) async {
    final tab = _tabs.firstWhere((t) => t.id == tabId);
    _activeTab = tab;
    _tabEvents.add(TabEvent(type: TabEventType.activated, tab: tab));
  }
  
  @override
  Future<void> moveTab(String tabId, int newIndex) async {
    final tab = _tabs.firstWhere((t) => t.id == tabId);
    _tabs.remove(tab);
    _tabs.insert(newIndex, tab);
    _tabEvents.add(TabEvent(type: TabEventType.moved, tab: tab));
  }
  
  @override
  Future<void> duplicateTab(String tabId) async {
    final original = _tabs.firstWhere((t) => t.id == tabId);
    final duplicate = TabModel(
      id: 'tab-${_tabs.length + 1}',
      title: '${original.title} (Copy)',
      contentType: original.contentType,
      metadata: Map.from(original.metadata),
    );
    _tabs.add(duplicate);
    _tabEvents.add(TabEvent(type: TabEventType.created, tab: duplicate));
  }
  
  @override
  bool canCloseTab(String tabId) {
    return !_modifiedTabs.contains(tabId);
  }
  
  @override
  Future<bool> saveTab(String tabId) async {
    _modifiedTabs.remove(tabId);
    _tabEvents.add(TabEvent(type: TabEventType.saved, tabId: tabId));
    return true;
  }
  
  @override
  Future<void> saveAllTabs() async {
    for (final tabId in _modifiedTabs.toList()) {
      await saveTab(tabId);
    }
  }
  
  @override
  void setTabModified(String tabId, bool modified) {
    if (modified) {
      _modifiedTabs.add(tabId);
    } else {
      _modifiedTabs.remove(tabId);
    }
    _tabEvents.add(TabEvent(type: TabEventType.modified, tabId: tabId));
  }
  
  void dispose() {
    _tabEvents.close();
  }
}

/// Mock implementation of ILayoutService
class MockLayoutService implements ILayoutService {
  final _layoutEvents = StreamController<LayoutEvent>.broadcast();
  LayoutModel _currentLayout = LayoutModel(id: 'default', name: 'Default');
  final _savedLayouts = <String, LayoutModel>{};
  
  @override
  Stream<LayoutEvent> get layoutEvents => _layoutEvents.stream;
  
  @override
  LayoutModel get currentLayout => _currentLayout;
  
  @override
  Future<void> splitPane({
    required String paneId,
    required SplitDirection direction,
    double? ratio,
  }) async {
    final newPane = PaneModel(
      id: 'pane-${_currentLayout.panes.length + 1}',
      direction: direction,
      ratio: ratio ?? 0.5,
    );
    _currentLayout = _currentLayout.copyWith(
      panes: [..._currentLayout.panes, newPane],
    );
    _layoutEvents.add(LayoutEvent(type: LayoutEventType.paneSplit, paneId: paneId));
  }
  
  @override
  Future<void> closePane(String paneId) async {
    _currentLayout = _currentLayout.copyWith(
      panes: _currentLayout.panes.where((p) => p.id != paneId).toList(),
    );
    _layoutEvents.add(LayoutEvent(type: LayoutEventType.paneClosed, paneId: paneId));
  }
  
  @override
  Future<void> focusPane(String paneId) async {
    _layoutEvents.add(LayoutEvent(type: LayoutEventType.paneFocused, paneId: paneId));
  }
  
  @override
  Future<void> resizePane(String paneId, Size newSize) async {
    _layoutEvents.add(LayoutEvent(
      type: LayoutEventType.paneResized,
      paneId: paneId,
      metadata: {'size': newSize},
    ));
  }
  
  @override
  Future<void> saveLayout(String name) async {
    _savedLayouts[name] = _currentLayout.copyWith(name: name);
    _layoutEvents.add(LayoutEvent(type: LayoutEventType.layoutSaved));
  }
  
  @override
  Future<void> loadLayout(String name) async {
    if (name == 'default') {
      _currentLayout = LayoutModel(id: 'default', name: 'Default');
    } else if (_savedLayouts.containsKey(name)) {
      _currentLayout = _savedLayouts[name]!;
    }
    _layoutEvents.add(LayoutEvent(type: LayoutEventType.layoutLoaded));
  }
  
  @override
  List<String> getSavedLayouts() {
    return _savedLayouts.keys.toList();
  }
  
  void dispose() {
    _layoutEvents.close();
  }
}

/// Mock implementation of IThemeService
class MockThemeService implements IThemeService {
  final _themeChanges = StreamController<ThemeData>.broadcast();
  ThemeData _currentTheme = ThemeData.light();
  ThemeMode _themeMode = ThemeMode.system;
  final _themes = <String, ThemeData>{
    'light': ThemeData.light(),
    'dark': ThemeData.dark(),
  };
  
  @override
  Stream<ThemeData> get themeChanges => _themeChanges.stream;
  
  @override
  ThemeData get currentTheme => _currentTheme;
  
  @override
  ThemeMode get themeMode => _themeMode;
  
  @override
  Future<void> setTheme(String themeId) async {
    if (_themes.containsKey(themeId)) {
      _currentTheme = _themes[themeId]!;
      _themeChanges.add(_currentTheme);
    }
  }
  
  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }
  
  @override
  Future<void> registerTheme(String id, ThemeData theme) async {
    _themes[id] = theme;
  }
  
  @override
  List<String> getAvailableThemes() {
    return _themes.keys.toList();
  }
  
  @override
  bool isThemeRegistered(String themeId) {
    return _themes.containsKey(themeId);
  }
  
  void dispose() {
    _themeChanges.close();
  }
}

/// Mock implementation of IConfigurationService
class MockConfigurationService implements IConfigurationService {
  final _configChanges = StreamController<ConfigurationChangeEvent>.broadcast();
  final _config = <String, dynamic>{};
  final _savedConfig = <String, dynamic>{};
  
  @override
  Stream<ConfigurationChangeEvent> get configurationChanges => _configChanges.stream;
  
  @override
  T? getValue<T>(String key, {T? defaultValue}) {
    return _config[key] as T? ?? defaultValue;
  }
  
  @override
  Future<void> setValue<T>(String key, T value) async {
    final oldValue = _config[key];
    _config[key] = value;
    _configChanges.add(ConfigurationChangeEvent(
      key: key,
      oldValue: oldValue,
      newValue: value,
    ));
  }
  
  @override
  Future<void> removeValue(String key) async {
    final oldValue = _config[key];
    _config.remove(key);
    _configChanges.add(ConfigurationChangeEvent(
      key: key,
      oldValue: oldValue,
      newValue: null,
    ));
  }
  
  @override
  Map<String, dynamic> getSection(String section) {
    final result = <String, dynamic>{};
    final prefix = '$section.';
    _config.forEach((key, value) {
      if (key.startsWith(prefix)) {
        final subKey = key.substring(prefix.length);
        result[subKey] = value;
      }
    });
    return result;
  }
  
  @override
  Future<void> updateSection(String section, Map<String, dynamic> values) async {
    for (final entry in values.entries) {
      await setValue('$section.${entry.key}', entry.value);
    }
  }
  
  @override
  Future<void> loadConfiguration() async {
    _config.clear();
    _config.addAll(_savedConfig);
  }
  
  @override
  Future<void> saveConfiguration() async {
    _savedConfig.clear();
    _savedConfig.addAll(_config);
  }
  
  @override
  Future<void> resetToDefaults() async {
    _config.clear();
  }
  
  void dispose() {
    _configChanges.close();
  }
}

/// Mock implementation of Configurable
class MockConfigurableService<T> implements Configurable<T> {
  T _configuration;
  
  MockConfigurableService(this._configuration);
  
  @override
  T get configuration => _configuration;
  
  @override
  Future<void> updateConfiguration(T config) async {
    _configuration = config;
  }
  
  @override
  Future<void> resetConfiguration() async {
    if (_configuration is Map) {
      (_configuration as Map).clear();
    }
  }
}

/// Mock implementation of ServiceBase
class MockServiceBase implements ServiceBase {
  ServiceStatus _status = ServiceStatus.uninitialized;
  final _statusChanges = StreamController<ServiceStatus>.broadcast();
  bool _isInitialized = false;
  bool _isDisposed = false;
  int restartCount = 0;
  final DateTime _startTime = DateTime.now();
  
  @override
  ServiceStatus get status => _status;
  
  @override
  Stream<ServiceStatus> get statusChanges => _statusChanges.stream;
  
  @override
  String get serviceName => 'MockService';
  
  @override
  bool get isInitialized => _isInitialized;
  
  @override
  bool get isDisposed => _isDisposed;
  
  @override
  Future<void> initialize() async {
    if (_isInitialized) {
      throw StateError('Service already initialized');
    }
    _setStatus(ServiceStatus.initializing);
    await Future.delayed(Duration(milliseconds: 10));
    _isInitialized = true;
    _setStatus(ServiceStatus.ready);
  }
  
  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      throw StateError('Service already disposed');
    }
    _setStatus(ServiceStatus.disposing);
    await Future.delayed(Duration(milliseconds: 10));
    _isDisposed = true;
    _setStatus(ServiceStatus.disposed);
    _statusChanges.close();
  }
  
  @override
  Future<void> restart() async {
    if (_isInitialized && !_isDisposed) {
      _setStatus(ServiceStatus.disposing);
      _isInitialized = false;
      await Future.delayed(Duration(milliseconds: 10));
      _setStatus(ServiceStatus.initializing);
      await Future.delayed(Duration(milliseconds: 10));
      _isInitialized = true;
      _setStatus(ServiceStatus.ready);
      restartCount++;
    }
  }
  
  @override
  Map<String, dynamic> getHealthStatus() {
    return {
      'status': _status == ServiceStatus.ready ? 'ready' : 'not ready',
      'uptime': DateTime.now().difference(_startTime),
      'memory': 1024 * 1024, // 1MB mock value
      'restarts': restartCount,
    };
  }
  
  void _setStatus(ServiceStatus status) {
    _status = status;
    _statusChanges.add(status);
  }
}