import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class Sidebar extends ConsumerStatefulWidget {
  const Sidebar({super.key});

  @override
  ConsumerState<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends ConsumerState<Sidebar> {
  int selectedIndex = 0;
  bool isExpanded = true;

  final List<SidebarSection> sections = [
    SidebarSection(
      title: 'Explorer',
      icon: Icons.folder_outlined,
      items: [
        SidebarItem('Open Folder', Icons.folder_open),
        SidebarItem('Recent', Icons.history),
      ],
    ),
    SidebarSection(
      title: 'Search',
      icon: Icons.search,
      items: [
        SidebarItem('Search Files', Icons.search),
        SidebarItem('Replace', Icons.find_replace),
      ],
    ),
    SidebarSection(
      title: 'Terminal',
      icon: Icons.terminal,
      items: [
        SidebarItem('New Terminal', Icons.add_box_outlined),
        SidebarItem('SSH Connections', MdiIcons.serverNetwork),
      ],
    ),
    SidebarSection(
      title: 'HTML Viewer',
      icon: Icons.web,
      items: [
        SidebarItem('Open HTML', Icons.html_outlined),
        SidebarItem('Recent Pages', Icons.history),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Activity Bar (Icons)
          Container(
            width: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.5),
            ),
            child: Column(
              children: [
                const SizedBox(height: 8),
                ...sections.asMap().entries.map((entry) {
                  final index = entry.key;
                  final section = entry.value;
                  return _buildActivityIcon(
                    icon: section.icon,
                    isSelected: selectedIndex == index,
                    onTap: () => setState(() {
                      if (selectedIndex == index) {
                        isExpanded = !isExpanded;
                      } else {
                        selectedIndex = index;
                        isExpanded = true;
                      }
                    }),
                    theme: theme,
                  );
                }),
              ],
            ),
          ),
          
          // Expanded Sidebar Content
          if (isExpanded)
            Expanded(
              child: Container(
                width: 200,
                color: theme.colorScheme.surface.withOpacity(0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(
                        sections[selectedIndex].title.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    
                    const Divider(height: 1),
                    
                    // Section Items
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        children: sections[selectedIndex].items.map((item) {
                          return _buildSidebarItem(item, theme);
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityIcon({
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            border: isSelected
                ? Border(
                    left: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 2,
                    ),
                  )
                : null,
          ),
          child: Icon(
            icon,
            size: 24,
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarItem(SidebarItem item, ThemeData theme) {
    return InkWell(
      onTap: () {
        // Handle item click
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Clicked: ${item.title}'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        child: Row(
          children: [
            Icon(
              item.icon,
              size: 18,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withOpacity(0.9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SidebarSection {
  final String title;
  final IconData icon;
  final List<SidebarItem> items;

  SidebarSection({
    required this.title,
    required this.icon,
    required this.items,
  });
}

class SidebarItem {
  final String title;
  final IconData icon;

  SidebarItem(this.title, this.icon);
}