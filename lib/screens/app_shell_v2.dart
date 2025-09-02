import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import '../widgets/sidebar.dart';
import '../widgets/bottom_panel.dart';
import '../widgets/right_panel.dart';
import '../widgets/editor_area_v2.dart';
import '../providers/layout_provider.dart';
import '../core/services/app_initializer.dart';
import '../core/services/keyboard_shortcut_manager.dart';

/// Enhanced app shell that uses the new plugin architecture
class AppShellV2 extends ConsumerStatefulWidget {
  const AppShellV2({super.key});

  @override
  ConsumerState<AppShellV2> createState() => _AppShellV2State();
}

class _AppShellV2State extends ConsumerState<AppShellV2> {
  late MultiSplitViewController _horizontalController;
  late MultiSplitViewController _verticalController;
  final AppInitializer _appInitializer = AppInitializer.instance;
  KeyboardShortcutManager? _shortcutManager;

  @override
  void initState() {
    super.initState();
    
    // Controllers for managing split views
    _horizontalController = MultiSplitViewController(
      areas: [
        Area(weight: 0.15, minimalWeight: 0.1), // Left sidebar
        Area(weight: 0.7, minimalWeight: 0.3),  // Main area
        Area(weight: 0.15, minimalWeight: 0.1), // Right panel
      ],
    );
    
    _verticalController = MultiSplitViewController(
      areas: [
        Area(weight: 0.75, minimalWeight: 0.3), // Editor area
        Area(weight: 0.25, minimalWeight: 0.15), // Bottom panel
      ],
    );
    
    // Initialize keyboard shortcuts if available
    if (_appInitializer.isInitialized) {
      _shortcutManager = KeyboardShortcutManager();
      _registerShortcuts();
    }
  }
  
  void _registerShortcuts() {
    if (_shortcutManager == null) return;
    
    // File shortcuts
    _shortcutManager!.registerShortcut(
      'ctrl+n',
      'New File',
      () => _appInitializer.commandExecutor.execute('file.new'),
    );
    
    _shortcutManager!.registerShortcut(
      'ctrl+o',
      'Open File',
      () => _appInitializer.commandExecutor.execute('file.open'),
    );
    
    _shortcutManager!.registerShortcut(
      'ctrl+s',
      'Save File',
      () => _appInitializer.commandExecutor.execute('file.save'),
    );
    
    // Tab shortcuts
    _shortcutManager!.registerShortcut(
      'ctrl+t',
      'New Terminal',
      () => _appInitializer.commandExecutor.execute('tab.new.terminal'),
    );
    
    _shortcutManager!.registerShortcut(
      'ctrl+w',
      'Close Tab',
      () => _appInitializer.commandExecutor.execute('tab.close'),
    );
    
    // Edit shortcuts
    _shortcutManager!.registerShortcut(
      'ctrl+z',
      'Undo',
      () => _appInitializer.commandExecutor.execute('edit.undo'),
    );
    
    _shortcutManager!.registerShortcut(
      'ctrl+shift+z',
      'Redo',
      () => _appInitializer.commandExecutor.execute('edit.redo'),
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    _shortcutManager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layoutState = ref.watch(layoutProvider);
    final theme = Theme.of(context);
    
    // Check if architecture is initialized
    if (!_appInitializer.isInitialized) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Initializing ViloTerm Architecture...',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          // Title Bar
          _buildTitleBar(theme),
          
          // Main Content Area
          Expanded(
            child: MultiSplitViewTheme(
              data: MultiSplitViewThemeData(
                dividerThickness: 1,
              ),
              child: MultiSplitView(
                controller: _horizontalController,
                axis: Axis.horizontal,
                children: [
                  // Left Sidebar
                  if (layoutState.showSidebar)
                    const Sidebar(),
                  
                  // Main Editor Area with Bottom Panel
                  MultiSplitView(
                    controller: _verticalController,
                    axis: Axis.vertical,
                    children: [
                      // Editor Area (using new architecture)
                      const EditorAreaV2(),
                      
                      // Bottom Panel
                      if (layoutState.showBottomPanel)
                        const BottomPanel(),
                    ],
                  ),
                  
                  // Right Panel
                  if (layoutState.showRightPanel)
                    const RightPanel(),
                ],
              ),
            ),
          ),
          
          // Status Bar
          _buildStatusBar(theme),
        ],
      ),
    );
  }

  Widget _buildTitleBar(ThemeData theme) {
    return Container(
      height: 35,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.95),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // App icon and title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  Icons.terminal,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'ViloTerm',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Plugin Architecture',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const Spacer(),
          
          // Layout controls
          Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.view_sidebar,
                  size: 16,
                  color: ref.watch(layoutProvider).showSidebar
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                onPressed: () {
                  ref.read(layoutProvider.notifier).toggleSidebar();
                },
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
                tooltip: 'Toggle Sidebar',
              ),
              IconButton(
                icon: Icon(
                  Icons.view_stream,
                  size: 16,
                  color: ref.watch(layoutProvider).showBottomPanel
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                onPressed: () {
                  ref.read(layoutProvider.notifier).toggleBottomPanel();
                },
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
                tooltip: 'Toggle Bottom Panel',
              ),
              IconButton(
                icon: Icon(
                  Icons.view_sidebar,
                  size: 16,
                  color: ref.watch(layoutProvider).showRightPanel
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                onPressed: () {
                  ref.read(layoutProvider.notifier).toggleRightPanel();
                },
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
                tooltip: 'Toggle Right Panel',
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(ThemeData theme) {
    return Container(
      height: 22,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Architecture status
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Architecture Ready',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          
          const VerticalDivider(width: 1),
          
          // Plugin count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Plugins: ${_appInitializer.pluginManager.getLoadedPlugins().length}',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          
          const VerticalDivider(width: 1),
          
          // Command count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Commands: ${_appInitializer.commandRegistry.getRegisteredCommands().length}',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          
          const Spacer(),
          
          // Shortcut hint
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Ctrl+T: New Terminal | Ctrl+W: Close Tab',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}