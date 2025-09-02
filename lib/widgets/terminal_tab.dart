import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';

class TerminalTab extends StatefulWidget {
  final String tabId;
  final String title;

  const TerminalTab({
    super.key,
    required this.tabId,
    required this.title,
  });

  @override
  State<TerminalTab> createState() => _TerminalTabState();
}

class _TerminalTabState extends State<TerminalTab> {
  late Terminal terminal;

  @override
  void initState() {
    super.initState();
    _initializeTerminal();
  }

  void _initializeTerminal() {
    terminal = Terminal();
    
    // Show welcome message
    _showWelcomeMessage();
  }

  void _showWelcomeMessage() {
    terminal.write('Welcome to ViloTerm Terminal\r\n');
    terminal.write('Local terminal simulation\r\n');
    terminal.write('\r\n');
    terminal.write('Available commands:\r\n');
    terminal.write('  help     - Show help message\r\n');
    terminal.write('  clear    - Clear terminal\r\n');
    terminal.write('  echo     - Echo text\r\n');
    terminal.write('  exit     - Close terminal\r\n');
    terminal.write('\r\n');
    terminal.write('viloterm@localhost:~\$ ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          // Terminal toolbar
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.3),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.surfaceVariant,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: Colors.green[400],
                ),
                const SizedBox(width: 8),
                Text(
                  'Local Terminal',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.content_copy, size: 16),
                  onPressed: () {
                    // Simple copy functionality
                    Clipboard.setData(const ClipboardData(text: 'Terminal content'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  tooltip: 'Copy',
                ),
                IconButton(
                  icon: const Icon(Icons.content_paste, size: 16),
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data != null && data.text != null) {
                      terminal.write(data.text!);
                    }
                  },
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  tooltip: 'Paste',
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 16),
                  onPressed: () {
                    // Clear and show welcome message
                    setState(() {
                      terminal = Terminal();
                      _showWelcomeMessage();
                    });
                  },
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  tooltip: 'Reset',
                ),
              ],
            ),
          ),
          
          // Terminal view
          Expanded(
            child: TerminalView(
              terminal,
              onSecondaryTapDown: (details, offset) {
                _showContextMenu(details.globalPosition);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showContextMenu(Offset position) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        PopupMenuItem(
          value: 'copy',
          child: const Text('Copy'),
          onTap: () {
            Clipboard.setData(const ClipboardData(text: 'Terminal content'));
          },
        ),
        PopupMenuItem(
          value: 'paste',
          child: const Text('Paste'),
          onTap: () async {
            final data = await Clipboard.getData('text/plain');
            if (data != null && data.text != null) {
              terminal.write(data.text!);
            }
          },
        ),
        PopupMenuItem(
          value: 'clear',
          child: const Text('Reset'),
          onTap: () {
            setState(() {
              terminal = Terminal();
              _showWelcomeMessage();
            });
          },
        ),
      ],
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// Simplified SSH Connection Info for future use
class SSHConnectionInfo {
  final String host;
  final int port;
  final String username;
  final String password;

  SSHConnectionInfo({
    required this.host,
    this.port = 22,
    required this.username,
    required this.password,
  });
}

// SSH Connection Dialog for future use
class SSHConnectionDialog extends StatefulWidget {
  final Function(SSHConnectionInfo) onConnect;

  const SSHConnectionDialog({
    super.key,
    required this.onConnect,
  });

  @override
  State<SSHConnectionDialog> createState() => _SSHConnectionDialogState();
}

class _SSHConnectionDialogState extends State<SSHConnectionDialog> {
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '22');
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('SSH Connection'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _hostController,
            decoration: const InputDecoration(
              labelText: 'Host',
              hintText: '192.168.1.100',
            ),
          ),
          TextField(
            controller: _portController,
            decoration: const InputDecoration(
              labelText: 'Port',
              hintText: '22',
            ),
            keyboardType: TextInputType.number,
          ),
          TextField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Username',
            ),
          ),
          TextField(
            controller: _passwordController,
            decoration: const InputDecoration(
              labelText: 'Password',
            ),
            obscureText: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onConnect(
              SSHConnectionInfo(
                host: _hostController.text,
                port: int.tryParse(_portController.text) ?? 22,
                username: _usernameController.text,
                password: _passwordController.text,
              ),
            );
          },
          child: const Text('Connect'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}