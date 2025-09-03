import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import '../widgets/sidebar.dart';
import '../widgets/bottom_panel.dart';
import '../widgets/right_panel.dart';
import '../widgets/editor_area.dart';
import '../providers/layout_provider.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late MultiSplitViewController _horizontalController;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }
  
  void _initializeControllers() {
    // Initialize horizontal controller only
    _horizontalController = MultiSplitViewController(
      areas: [
        Area(weight: 0.15, minimalWeight: 0.1), // Left sidebar
        Area(weight: 0.7, minimalWeight: 0.3),  // Main area
        Area(weight: 0.15, minimalWeight: 0.1), // Right panel
      ],
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layoutState = ref.watch(layoutProvider);
    final theme = Theme.of(context);
    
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
                  _MainContentArea(
                    showBottomPanel: layoutState.showBottomPanel,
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
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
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
          const Spacer(),
          // View toggle buttons
          IconButton(
            icon: const Icon(Icons.view_sidebar, size: 18),
            onPressed: () => ref.read(layoutProvider.notifier).toggleSidebar(),
            tooltip: 'Toggle Sidebar',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
          ),
          IconButton(
            icon: const Icon(Icons.vertical_split, size: 18),
            onPressed: () => ref.read(layoutProvider.notifier).toggleRightPanel(),
            tooltip: 'Toggle Right Panel',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
          ),
          IconButton(
            icon: const Icon(Icons.horizontal_split, size: 18),
            onPressed: () => ref.read(layoutProvider.notifier).toggleBottomPanel(),
            tooltip: 'Toggle Bottom Panel',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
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
          const SizedBox(width: 8),
          Icon(
            Icons.check_circle_outline,
            size: 14,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 4),
          Text(
            'Ready',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
          const Spacer(),
          Text(
            'UTF-8',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            'Ln 1, Col 1',
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// Separate widget to isolate the nested MultiSplitView
class _MainContentArea extends StatefulWidget {
  final bool showBottomPanel;

  const _MainContentArea({
    required this.showBottomPanel,
  });

  @override
  State<_MainContentArea> createState() => _MainContentAreaState();
}

class _MainContentAreaState extends State<_MainContentArea> {
  late MultiSplitViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MultiSplitViewController(
      areas: [
        Area(weight: 0.75, minimalWeight: 0.3), // Editor area
        Area(weight: 0.25, minimalWeight: 0.15), // Bottom panel
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiSplitView(
      controller: _controller,
      axis: Axis.vertical,
      children: [
        // Editor Area
        const EditorArea(),
        
        // Bottom Panel
        if (widget.showBottomPanel)
          const BottomPanel(),
      ],
    );
  }
}