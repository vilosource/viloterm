import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RightPanel extends ConsumerStatefulWidget {
  const RightPanel({super.key});

  @override
  ConsumerState<RightPanel> createState() => _RightPanelState();
}

class _RightPanelState extends ConsumerState<RightPanel>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
          left: BorderSide(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            height: 35,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.5),
            ),
            child: TabBar(
              controller: _tabController,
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
              tabs: const [
                Tab(text: 'Outline'),
                Tab(text: 'Timeline'),
                Tab(text: 'Properties'),
              ],
            ),
          ),
          
          // Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOutlineTab(theme),
                _buildTimelineTab(theme),
                _buildPropertiesTab(theme),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildOutlineTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOutlineItem(
            icon: Icons.folder_open,
            title: 'Document',
            theme: theme,
            children: [
              _buildOutlineItem(
                icon: Icons.html,
                title: '<html>',
                theme: theme,
                indent: 16,
                children: [
                  _buildOutlineItem(
                    icon: Icons.code,
                    title: '<head>',
                    theme: theme,
                    indent: 32,
                  ),
                  _buildOutlineItem(
                    icon: Icons.code,
                    title: '<body>',
                    theme: theme,
                    indent: 32,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildOutlineItem({
    required IconData icon,
    required String title,
    required ThemeData theme,
    double indent = 0,
    List<Widget>? children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: indent, top: 4, bottom: 4),
          child: InkWell(
            onTap: () {},
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: theme.colorScheme.primary.withOpacity(0.7),
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (children != null) ...children,
      ],
    );
  }
  
  Widget _buildTimelineTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTimelineItem(
            time: '10:45 AM',
            action: 'File opened',
            theme: theme,
          ),
          _buildTimelineItem(
            time: '10:42 AM',
            action: 'Terminal started',
            theme: theme,
          ),
          _buildTimelineItem(
            time: '10:40 AM',
            action: 'Application launched',
            theme: theme,
          ),
        ],
      ),
    );
  }
  
  Widget _buildTimelineItem({
    required String time,
    required String action,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            time,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              action,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPropertiesTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPropertyItem(
            label: 'Type',
            value: 'HTML Document',
            theme: theme,
          ),
          _buildPropertyItem(
            label: 'Size',
            value: '2.4 KB',
            theme: theme,
          ),
          _buildPropertyItem(
            label: 'Modified',
            value: 'Today, 10:45 AM',
            theme: theme,
          ),
          _buildPropertyItem(
            label: 'Encoding',
            value: 'UTF-8',
            theme: theme,
          ),
        ],
      ),
    );
  }
  
  Widget _buildPropertyItem({
    required String label,
    required String value,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}