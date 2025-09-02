import 'dart:async';
import '../../models/tab_model.dart';

/// Event types for tab-related changes
enum TabEventType {
  created,
  activated,
  closed,
  modified,
  saved,
  moved,
}

/// Event emitted when tab state changes
class TabEvent {
  final TabEventType type;
  final TabModel? tab;
  final String? tabId;
  final Map<String, dynamic>? metadata;
  
  const TabEvent({
    required this.type,
    this.tab,
    this.tabId,
    this.metadata,
  });
}

/// Interface for tab management service
abstract class ITabManager {
  /// Stream of tab events
  Stream<TabEvent> get tabEvents;
  
  /// List of all open tabs
  List<TabModel> get tabs;
  
  /// Currently active tab
  TabModel? get activeTab;
  
  /// Create a new tab
  Future<TabModel> createTab({
    required String title,
    required String contentType,
    Map<String, dynamic>? metadata,
  });
  
  /// Close a tab
  Future<void> closeTab(String tabId);
  
  /// Activate a tab (make it the current tab)
  Future<void> activateTab(String tabId);
  
  /// Move a tab to a new position
  Future<void> moveTab(String tabId, int newIndex);
  
  /// Duplicate a tab
  Future<void> duplicateTab(String tabId);
  
  /// Check if a tab can be closed (e.g., no unsaved changes)
  bool canCloseTab(String tabId);
  
  /// Save a tab's content
  Future<bool> saveTab(String tabId);
  
  /// Save all tabs
  Future<void> saveAllTabs();
  
  /// Mark a tab as modified/unmodified
  void setTabModified(String tabId, bool modified);
}