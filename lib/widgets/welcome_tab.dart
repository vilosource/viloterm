import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../providers/editor_provider.dart';

class WelcomeTab extends ConsumerWidget {
  const WelcomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    return Container(
      color: theme.colorScheme.surface,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          padding: const EdgeInsets.all(32),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
              // Logo
              Icon(
                Icons.terminal,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              
              // Title
              Text(
                'Welcome to ViloTerm',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              
              // Subtitle
              Text(
                'A VSCode-like terminal and HTML viewer',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 48),
              
              // Quick Actions
              Text(
                'Start',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),
              
              // Action Cards
              _buildActionCard(
                icon: Icons.terminal,
                title: 'Open Terminal',
                subtitle: 'Start a new terminal session',
                onTap: () {
                  _openTerminal(ref);
                },
                theme: theme,
              ),
              const SizedBox(height: 12),
              
              _buildActionCard(
                icon: MdiIcons.serverNetwork,
                title: 'SSH Connection',
                subtitle: 'Connect to a remote server',
                onTap: () {
                  _openSSHConnection(ref);
                },
                theme: theme,
              ),
              const SizedBox(height: 12),
              
              _buildActionCard(
                icon: Icons.html,
                title: 'Open HTML File',
                subtitle: 'View HTML documents',
                onTap: () {
                  _openHTMLFile(ref);
                },
                theme: theme,
              ),
              const SizedBox(height: 12),
              
              _buildActionCard(
                icon: Icons.folder_open,
                title: 'Open Folder',
                subtitle: 'Browse project files',
                onTap: () {
                  _openFolder(ref);
                },
                theme: theme,
              ),
              
              const SizedBox(height: 48),
              
              // Recent Files Section
              Text(
                'Recent',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),
              
              _buildRecentItem(
                icon: Icons.html,
                path: '/home/user/Documents/index.html',
                theme: theme,
              ),
              _buildRecentItem(
                icon: Icons.terminal,
                path: 'SSH: user@192.168.1.100',
                theme: theme,
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: theme.colorScheme.surfaceVariant,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 32,
              color: theme.colorScheme.primary.withOpacity(0.8),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.colorScheme.onSurface.withOpacity(0.3),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRecentItem({
    required IconData icon,
    required String path,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: () {
        // Open recent item
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                path,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTerminal(WidgetRef ref) {
    final editorState = ref.read(editorProvider);
    if (editorState.panes.isNotEmpty) {
      // Use the first available pane ID
      final paneId = editorState.panes.first.id;
      ref.read(editorProvider.notifier).addTab(
        paneId: paneId,
        tab: EditorTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: 'Terminal',
          type: TabType.terminal,
          icon: Icons.terminal,
        ),
      );
    }
  }

  void _openSSHConnection(WidgetRef ref) {
    final editorState = ref.read(editorProvider);
    if (editorState.panes.isNotEmpty) {
      final paneId = editorState.panes.first.id;
      ref.read(editorProvider.notifier).addTab(
        paneId: paneId,
        tab: EditorTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: 'SSH Connection',
          type: TabType.terminal, // SSH uses terminal type
          icon: Icons.cloud,
        ),
      );
    }
  }

  void _openHTMLFile(WidgetRef ref) {
    final editorState = ref.read(editorProvider);
    if (editorState.panes.isNotEmpty) {
      final paneId = editorState.panes.first.id;
      ref.read(editorProvider.notifier).addTab(
        paneId: paneId,
        tab: EditorTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: 'HTML Viewer',
          type: TabType.htmlViewer,
          icon: Icons.html,
        ),
      );
    }
  }

  void _openFolder(WidgetRef ref) {
    final editorState = ref.read(editorProvider);
    if (editorState.panes.isNotEmpty) {
      final paneId = editorState.panes.first.id;
      ref.read(editorProvider.notifier).addTab(
        paneId: paneId,
        tab: EditorTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: 'File Explorer',
          type: TabType.welcome, // Using welcome type as placeholder
          icon: Icons.folder_open,
        ),
      );
    }
  }
}