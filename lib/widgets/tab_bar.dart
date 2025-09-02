import 'package:flutter/material.dart';
import '../providers/editor_provider.dart';

class EditorTabBar extends StatelessWidget {
  final String paneId;
  final List<EditorTab> tabs;
  final String? activeTabId;
  final Function(String) onTabSelected;
  final Function(String) onTabClosed;
  final VoidCallback onNewTab;

  const EditorTabBar({
    super.key,
    required this.paneId,
    required this.tabs,
    required this.activeTabId,
    required this.onTabSelected,
    required this.onTabClosed,
    required this.onNewTab,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      height: 35,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.5),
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
              itemCount: tabs.length,
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final isActive = tab.id == activeTabId;
                
                return _buildTab(
                  tab: tab,
                  isActive: isActive,
                  onTap: () => onTabSelected(tab.id),
                  onClose: () => onTabClosed(tab.id),
                  theme: theme,
                );
              },
            ),
          ),
          
          // Add Tab Button
          IconButton(
            icon: const Icon(Icons.add, size: 18),
            onPressed: onNewTab,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            tooltip: 'New Tab',
          ),
          
          // More Actions
          IconButton(
            icon: const Icon(Icons.more_vert, size: 18),
            onPressed: () => _showMoreMenu(context),
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            tooltip: 'More Actions',
          ),
          
          const SizedBox(width: 8),
        ],
      ),
    );
  }
  
  Widget _buildTab({
    required EditorTab tab,
    required bool isActive,
    required VoidCallback onTap,
    required VoidCallback onClose,
    required ThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 120,
          maxWidth: 200,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? theme.colorScheme.surface
              : theme.colorScheme.surface.withOpacity(0.3),
          border: Border(
            right: BorderSide(
              color: theme.colorScheme.surfaceVariant,
              width: 1,
            ),
            bottom: isActive
                ? BorderSide(
                    color: theme.colorScheme.primary,
                    width: 2,
                  )
                : BorderSide.none,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tab Icon
              Icon(
                tab.icon,
                size: 14,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.6),
              ),
              const SizedBox(width: 6),
              
              // Tab Title
              Expanded(
                child: Text(
                  tab.title,
                  style: TextStyle(
                    fontSize: 12,
                    color: isActive
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              
              // Dirty Indicator
              if (tab.isDirty)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                ),
              
              // Close Button
              InkWell(
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  void _showMoreMenu(BuildContext context) {
    showMenu(
      context: context,
      position: const RelativeRect.fromLTRB(100, 100, 0, 100),
      items: const [
        PopupMenuItem(
          value: 'close_all',
          child: Text('Close All Tabs'),
        ),
        PopupMenuItem(
          value: 'close_others',
          child: Text('Close Other Tabs'),
        ),
        PopupMenuItem(
          value: 'split_horizontal',
          child: Text('Split Horizontal'),
        ),
        PopupMenuItem(
          value: 'split_vertical',
          child: Text('Split Vertical'),
        ),
      ],
    );
  }
}