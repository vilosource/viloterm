import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class BottomPanel extends ConsumerStatefulWidget {
  const BottomPanel({super.key});

  @override
  ConsumerState<BottomPanel> createState() => _BottomPanelState();
}

class _BottomPanelState extends ConsumerState<BottomPanel>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  final List<BottomPanelTab> panelTabs = [
    BottomPanelTab(
      title: 'Problems',
      icon: Icons.error_outline,
      badge: '0',
    ),
    BottomPanelTab(
      title: 'Output',
      icon: Icons.terminal_outlined,
    ),
    BottomPanelTab(
      title: 'Debug Console',
      icon: Icons.bug_report_outlined,
    ),
    BottomPanelTab(
      title: 'Terminal',
      icon: Icons.terminal,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: panelTabs.length,
      vsync: this,
      initialIndex: 3, // Default to Terminal tab
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Tab Header
          Container(
            height: 35,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.5),
            ),
            child: Row(
              children: [
                // Tabs
                Expanded(
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelColor: theme.colorScheme.onSurface,
                    unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
                    labelStyle: const TextStyle(fontSize: 12),
                    indicator: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                    tabs: panelTabs.map((tab) => _buildTab(tab, theme)).toList(),
                  ),
                ),
                
                // Action Buttons
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add, size: 16),
                      onPressed: () {
                        // Add new terminal
                      },
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      tooltip: 'New Terminal',
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 16),
                      onPressed: () {
                        // Clear output
                      },
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      tooltip: 'Clear',
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        // Close panel
                      },
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      tooltip: 'Close Panel',
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProblemsTab(theme),
                _buildOutputTab(theme),
                _buildDebugConsoleTab(theme),
                _buildTerminalTab(theme),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTab(BottomPanelTab tab, ThemeData theme) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tab.icon, size: 14),
          const SizedBox(width: 6),
          Text(tab.title),
          if (tab.badge != null) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tab.badge!,
                style: TextStyle(
                  fontSize: 10,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildProblemsTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No problems have been detected in the workspace.',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildOutputTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      color: theme.colorScheme.surface.withOpacity(0.3),
      child: SelectableText(
        '[2024-01-15 10:30:45] Application started\n'
        '[2024-01-15 10:30:45] Loading configuration...\n'
        '[2024-01-15 10:30:46] Configuration loaded successfully\n'
        '[2024-01-15 10:30:46] Initializing services...\n'
        '[2024-01-15 10:30:47] All services initialized\n'
        '[2024-01-15 10:30:47] Application ready',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 12,
          color: theme.colorScheme.onSurface.withOpacity(0.8),
        ),
      ),
    );
  }
  
  Widget _buildDebugConsoleTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Debug console is not active.',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTerminalTab(ThemeData theme) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            'viloterm@localhost:~\$ ',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Colors.green[400],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Terminal emulator will be integrated here',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Colors.grey[400],
            ),
          ),
        ],
      ),
    );
  }
}

class BottomPanelTab {
  final String title;
  final IconData icon;
  final String? badge;

  BottomPanelTab({
    required this.title,
    required this.icon,
    this.badge,
  });
}