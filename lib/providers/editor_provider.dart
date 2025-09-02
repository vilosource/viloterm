import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

enum TabType {
  welcome,
  htmlViewer,
  terminal,
  textEditor,
}

class EditorTab {
  final String id;
  final String title;
  final TabType type;
  final IconData icon;
  final String? filePath;
  final bool isDirty;

  EditorTab({
    required this.id,
    required this.title,
    required this.type,
    required this.icon,
    this.filePath,
    this.isDirty = false,
  });

  EditorTab copyWith({
    String? id,
    String? title,
    TabType? type,
    IconData? icon,
    String? filePath,
    bool? isDirty,
  }) {
    return EditorTab(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      filePath: filePath ?? this.filePath,
      isDirty: isDirty ?? this.isDirty,
    );
  }
}

class EditorPane {
  final String id;
  final List<EditorTab> tabs;
  final String? activeTabId;

  EditorPane({
    required this.id,
    required this.tabs,
    this.activeTabId,
  });

  EditorPane copyWith({
    String? id,
    List<EditorTab>? tabs,
    String? activeTabId,
  }) {
    return EditorPane(
      id: id ?? this.id,
      tabs: tabs ?? this.tabs,
      activeTabId: activeTabId ?? this.activeTabId,
    );
  }
}

class EditorState {
  final List<EditorPane> panes;
  final String? activePaneId;
  final Axis splitDirection;

  EditorState({
    required this.panes,
    this.activePaneId,
    this.splitDirection = Axis.horizontal,
  });

  EditorState copyWith({
    List<EditorPane>? panes,
    String? activePaneId,
    Axis? splitDirection,
  }) {
    return EditorState(
      panes: panes ?? this.panes,
      activePaneId: activePaneId ?? this.activePaneId,
      splitDirection: splitDirection ?? this.splitDirection,
    );
  }
}

class EditorNotifier extends StateNotifier<EditorState> {
  final _uuid = const Uuid();
  
  EditorNotifier() : super(
    EditorState(
      panes: [
        EditorPane(
          id: const Uuid().v4(),
          tabs: [
            EditorTab(
              id: const Uuid().v4(),
              title: 'Welcome',
              type: TabType.welcome,
              icon: Icons.home,
            ),
          ],
          activeTabId: null,
        ),
      ],
    ),
  ) {
    // Set the first tab as active
    if (state.panes.isNotEmpty && state.panes.first.tabs.isNotEmpty) {
      state = state.copyWith(
        panes: [
          state.panes.first.copyWith(
            activeTabId: state.panes.first.tabs.first.id,
          ),
        ],
        activePaneId: state.panes.first.id,
      );
    }
  }

  void addTab({required String paneId, required EditorTab tab}) {
    final panes = state.panes.map((pane) {
      if (pane.id == paneId) {
        return pane.copyWith(
          tabs: [...pane.tabs, tab],
          activeTabId: tab.id,
        );
      }
      return pane;
    }).toList();
    
    state = state.copyWith(panes: panes);
  }

  void closeTab(String paneId, String tabId) {
    final panes = state.panes.map((pane) {
      if (pane.id == paneId) {
        final newTabs = pane.tabs.where((tab) => tab.id != tabId).toList();
        String? newActiveTabId = pane.activeTabId;
        
        if (newActiveTabId == tabId && newTabs.isNotEmpty) {
          newActiveTabId = newTabs.last.id;
        } else if (newTabs.isEmpty) {
          newActiveTabId = null;
        }
        
        return pane.copyWith(
          tabs: newTabs,
          activeTabId: newActiveTabId,
        );
      }
      return pane;
    }).toList();
    
    state = state.copyWith(panes: panes);
  }

  void setActiveTab(String paneId, String tabId) {
    final panes = state.panes.map((pane) {
      if (pane.id == paneId) {
        return pane.copyWith(activeTabId: tabId);
      }
      return pane;
    }).toList();
    
    state = state.copyWith(
      panes: panes,
      activePaneId: paneId,
    );
  }

  void splitPane({required String paneId, required Axis direction}) {
    final newPaneId = _uuid.v4();
    final newPane = EditorPane(
      id: newPaneId,
      tabs: [
        EditorTab(
          id: _uuid.v4(),
          title: 'Welcome',
          type: TabType.welcome,
          icon: Icons.home,
        ),
      ],
    );
    
    state = state.copyWith(
      panes: [...state.panes, newPane],
      splitDirection: direction,
    );
  }

  void closePane(String paneId) {
    if (state.panes.length <= 1) return;
    
    final panes = state.panes.where((pane) => pane.id != paneId).toList();
    String? newActivePaneId = state.activePaneId;
    
    if (newActivePaneId == paneId && panes.isNotEmpty) {
      newActivePaneId = panes.first.id;
    }
    
    state = state.copyWith(
      panes: panes,
      activePaneId: newActivePaneId,
    );
  }
}

final editorProvider = StateNotifierProvider<EditorNotifier, EditorState>((ref) {
  return EditorNotifier();
});