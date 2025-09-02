import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import '../providers/editor_provider_v2.dart';
import '../core/services/app_initializer.dart';
import '../core/models/tab_model.dart';
import '../core/content/content_provider.dart';
import 'tab_bar.dart';

/// Enhanced editor area that uses content providers
class EditorAreaV2 extends ConsumerStatefulWidget {
  const EditorAreaV2({super.key});

  @override
  ConsumerState<EditorAreaV2> createState() => _EditorAreaV2State();
}

class _EditorAreaV2State extends ConsumerState<EditorAreaV2> {
  late MultiSplitViewController _splitController;
  final AppInitializer _appInitializer = AppInitializer.instance;
  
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
    final editorState = ref.watch(editorProviderV2);
    final theme = Theme.of(context);
    
    // Show welcome if no panes have tabs
    final hasContent = editorState.panes.any((pane) => pane.tabs.isNotEmpty);
    if (!hasContent) {
      return _buildWelcomeScreen(context);
    }
    
    // Single pane or multi-pane view
    if (editorState.panes.length == 1) {
      return _buildPane(editorState.panes.first, theme);
    }
    
    // Multi-pane split view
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
  
  Widget _buildWelcomeScreen(BuildContext context) {
    if (!_appInitializer.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    final welcomeProvider = _appInitializer.pluginManager
        .getPlugin('welcome-provider') as ContentProvider?;
    
    if (welcomeProvider != null) {
      final tab = TabModel(
        id: 'welcome-default',
        title: 'Welcome',
        contentType: 'welcome',
      );
      return welcomeProvider.buildContent(context, tab);
    }
    
    // Fallback if no welcome provider
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.rocket_launch, size: 64),
          const SizedBox(height: 16),
          const Text(
            'Welcome to ViloTerm',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(editorProviderV2.notifier).createTerminalTab();
                },
                icon: const Icon(Icons.terminal),
                label: const Text('New Terminal'),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(editorProviderV2.notifier).createHtmlTab();
                },
                icon: const Icon(Icons.html),
                label: const Text('HTML Viewer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildPane(EditorPaneV2 pane, ThemeData theme) {
    if (pane.tabs.isEmpty) {
      return Container(
        color: theme.colorScheme.surface,
        child: const Center(
          child: Text('No tabs open'),
        ),
      );
    }
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
      ),
      child: Column(
        children: [
          // Tab Bar
          _buildTabBar(pane, theme),
          
          // Tab Content
          Expanded(
            child: _buildTabContent(pane),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTabBar(EditorPaneV2 pane, ThemeData theme) {
    return Container(
      height: 35,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Tabs
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: pane.tabs.length,
              itemBuilder: (context, index) {
                final tab = pane.tabs[index];
                final isActive = tab.id == pane.activeTabId;
                
                return GestureDetector(
                  onTap: () {
                    ref.read(editorProviderV2.notifier)
                        .setActiveTab(pane.id, tab.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isActive 
                          ? theme.colorScheme.background
                          : theme.colorScheme.surface,
                      border: Border(
                        right: BorderSide(
                          color: theme.colorScheme.surfaceVariant,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Tab icon
                        Icon(
                          _getTabIcon(tab),
                          size: 14,
                          color: theme.colorScheme.onSurface,
                        ),
                        const SizedBox(width: 6),
                        // Tab title
                        Text(
                          tab.title,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Close button
                        InkWell(
                          onTap: () {
                            ref.read(editorProviderV2.notifier)
                                .closeTab(pane.id, tab.id);
                          },
                          child: Icon(
                            Icons.close,
                            size: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          // New tab button
          IconButton(
            icon: const Icon(Icons.add, size: 18),
            onPressed: () => _showNewTabMenu(context, pane.id),
            padding: const EdgeInsets.all(8),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTabContent(EditorPaneV2 pane) {
    final activeTab = pane.tabs.firstWhere(
      (tab) => tab.id == pane.activeTabId,
      orElse: () => pane.tabs.first,
    );
    
    if (!_appInitializer.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    
    // Get the appropriate content provider for this tab
    final provider = _appInitializer.pluginManager
        .getProviderForContentType(activeTab.contentType);
    
    if (provider != null) {
      return provider.buildContent(context, activeTab);
    }
    
    // Fallback if no provider found
    return Center(
      child: Text('No provider for content type: ${activeTab.contentType}'),
    );
  }
  
  IconData _getTabIcon(TabModel tab) {
    switch (tab.contentType) {
      case 'welcome':
        return Icons.home;
      case 'terminal':
        return Icons.terminal;
      case 'html':
        return Icons.html;
      default:
        return Icons.description;
    }
  }
  
  void _showNewTabMenu(BuildContext context, String paneId) {
    final theme = Theme.of(context);
    
    showMenu(
      context: context,
      position: const RelativeRect.fromLTRB(100, 100, 100, 100),
      items: [
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.terminal, size: 18, color: theme.colorScheme.onSurface),
              const SizedBox(width: 8),
              const Text('Terminal'),
            ],
          ),
          onTap: () {
            ref.read(editorProviderV2.notifier).createTerminalTab();
          },
        ),
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.html, size: 18, color: theme.colorScheme.onSurface),
              const SizedBox(width: 8),
              const Text('HTML Viewer'),
            ],
          ),
          onTap: () {
            ref.read(editorProviderV2.notifier).createHtmlTab();
          },
        ),
      ],
    );
  }
}