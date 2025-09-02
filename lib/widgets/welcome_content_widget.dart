import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../core/models/tab_model.dart';
import '../providers/welcome_content_provider.dart';

/// Widget that displays the welcome screen content
class WelcomeContentWidget extends StatefulWidget {
  final Future<TabModel> Function() onNewTerminal;
  final Future<TabModel> Function(String host) onSshConnection;
  final Future<TabModel> Function(String filePath) onOpenHtml;
  final Future<TabModel> Function(String folderPath) onOpenFolder;
  final Future<TabModel> Function(RecentFileItem item) onOpenRecent;
  final Future<List<RecentFileItem>> Function() getRecentFiles;

  const WelcomeContentWidget({
    super.key,
    required this.onNewTerminal,
    required this.onSshConnection,
    required this.onOpenHtml,
    required this.onOpenFolder,
    required this.onOpenRecent,
    required this.getRecentFiles,
  });

  @override
  State<WelcomeContentWidget> createState() => _WelcomeContentWidgetState();
}

class _WelcomeContentWidgetState extends State<WelcomeContentWidget> {
  List<RecentFileItem> _recentFiles = [];
  bool _loadingRecent = false;

  @override
  void initState() {
    super.initState();
    _loadRecentFiles();
  }

  Future<void> _loadRecentFiles() async {
    if (!mounted) return;
    
    setState(() {
      _loadingRecent = true;
    });

    try {
      final recentFiles = await widget.getRecentFiles();
      if (mounted) {
        setState(() {
          _recentFiles = recentFiles;
          _loadingRecent = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _recentFiles = [];
          _loadingRecent = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      color: theme.colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                  onTap: () async {
                    try {
                      await widget.onNewTerminal();
                    } catch (e) {
                      // Handle error gracefully
                    }
                  },
                  theme: theme,
                ),
                const SizedBox(height: 12),
                
                _buildActionCard(
                  icon: MdiIcons.serverNetwork,
                  title: 'SSH Connection',
                  subtitle: 'Connect to a remote server',
                  onTap: () async {
                    try {
                      await widget.onSshConnection('user@example.com');
                    } catch (e) {
                      // Handle error gracefully
                    }
                  },
                  theme: theme,
                ),
                const SizedBox(height: 12),
                
                _buildActionCard(
                  icon: Icons.html,
                  title: 'Open HTML File',
                  subtitle: 'View HTML documents',
                  onTap: () async {
                    try {
                      await widget.onOpenHtml('/path/to/file.html');
                    } catch (e) {
                      // Handle error gracefully
                    }
                  },
                  theme: theme,
                ),
                const SizedBox(height: 12),
                
                _buildActionCard(
                  icon: Icons.folder_open,
                  title: 'Open Folder',
                  subtitle: 'Browse project files',
                  onTap: () async {
                    try {
                      await widget.onOpenFolder('/path/to/folder');
                    } catch (e) {
                      // Handle error gracefully
                    }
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
                
                if (_loadingRecent)
                  const CircularProgressIndicator()
                else if (_recentFiles.isNotEmpty)
                  ..._recentFiles.map((item) => _buildRecentItem(
                    icon: _getIconForType(item.type),
                    path: item.path,
                    onTap: () async {
                      try {
                        await widget.onOpenRecent(item);
                      } catch (e) {
                        // Handle error gracefully
                      }
                    },
                    theme: theme,
                  ))
                else
                  Text(
                    'No recent files',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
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
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: onTap,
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

  IconData _getIconForType(String type) {
    switch (type) {
      case 'html':
        return Icons.html;
      case 'ssh':
        return MdiIcons.serverNetwork;
      case 'terminal':
        return Icons.terminal;
      case 'folder':
        return Icons.folder;
      default:
        return Icons.description;
    }
  }
}

