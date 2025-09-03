import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import '../providers/editor_provider.dart';
import 'tab_bar.dart';
import 'welcome_tab.dart';
import 'html_viewer_tab.dart';
import 'terminal_tab.dart';
import '../providers/terminal_content_provider.dart';
import '../core/models/tab_model.dart';

class EditorArea extends ConsumerStatefulWidget {
  const EditorArea({super.key});

  @override
  ConsumerState<EditorArea> createState() => _EditorAreaState();
}

class _EditorAreaState extends ConsumerState<EditorArea> {
  late MultiSplitViewController _splitController;
  
  @override
  void initState() {
    super.initState();
    _splitController = MultiSplitViewController(
      areas: [Area(weight: 1)],
    );
  }
  
  @override
  void dispose() {
    _splitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorProvider);
    final theme = Theme.of(context);
    
    if (editorState.panes.isEmpty) {
      return const WelcomeTab();
    }
    
    return MultiSplitViewTheme(
      data: MultiSplitViewThemeData(
        dividerThickness: 2,
      ),
      child: MultiSplitView(
        controller: _splitController,
        axis: editorState.splitDirection,
        children: editorState.panes.map((pane) {
          return _buildPane(pane, theme);
        }).toList(),
      ),
    );
  }
  
  Widget _buildPane(EditorPane pane, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
      ),
      child: Column(
        children: [
          // Tab Bar
          EditorTabBar(
            paneId: pane.id,
            tabs: pane.tabs,
            activeTabId: pane.activeTabId,
            onTabSelected: (tabId) {
              ref.read(editorProvider.notifier).setActiveTab(pane.id, tabId);
            },
            onTabClosed: (tabId) {
              ref.read(editorProvider.notifier).closeTab(pane.id, tabId);
            },
            onNewTab: () {
              _showNewTabMenu(context, pane.id);
            },
          ),
          
          // Tab Content
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.transparent), // Debug constraint boundary
              ),
              child: IndexedStack(
                index: pane.tabs.indexWhere((tab) => tab.id == pane.activeTabId),
                children: pane.tabs.map((tab) {
                  return _buildTabContent(tab);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTabContent(EditorTab tab) {
    switch (tab.type) {
      case TabType.welcome:
        return const WelcomeTab();
      case TabType.htmlViewer:
        return HtmlViewerTab(
          tabId: tab.id,
          filePath: tab.filePath,
        );
      case TabType.terminal:
        // Use the terminal content provider with enhanced terminal
        final provider = TerminalContentProvider();
        // Initialize the provider if needed
        if (!provider.isInitialized) {
          provider.initialize();
        }
        final tabModel = TabModel(
          id: tab.id,
          title: tab.title,
          contentType: 'terminal',
          metadata: {
            'type': 'local',
          },
        );
        return provider.buildContent(context, tabModel);
      default:
        return Center(
          child: Text('Unknown tab type: ${tab.type}'),
        );
    }
  }
  
  void _showNewTabMenu(BuildContext context, String paneId) {
    final theme = Theme.of(context);
    
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(100, 100, 100, 100),
      items: [
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.html, size: 18, color: theme.colorScheme.onSurface),
              const SizedBox(width: 8),
              const Text('HTML Viewer'),
            ],
          ),
          onTap: () {
            ref.read(editorProvider.notifier).addTab(
              paneId: paneId,
              tab: EditorTab(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: 'New HTML',
                type: TabType.htmlViewer,
                icon: Icons.html,
              ),
            );
          },
        ),
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.terminal, size: 18, color: theme.colorScheme.onSurface),
              const SizedBox(width: 8),
              const Text('Terminal'),
            ],
          ),
          onTap: () {
            ref.read(editorProvider.notifier).addTab(
              paneId: paneId,
              tab: EditorTab(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: 'Terminal',
                type: TabType.terminal,
                icon: Icons.terminal,
              ),
            );
          },
        ),
      ],
    );
  }
}