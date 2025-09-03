import 'dart:io';
import 'package:flutter_pty/flutter_pty.dart';

class PTYService {
  static Pty createLocalTerminal() {
    final shell = _getDefaultShell();
    return Pty.start(shell, environment: Platform.environment);
  }
  
  static String _getDefaultShell() {
    if (Platform.isWindows) {
      // Try PowerShell first, fall back to cmd
      return File('C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe').existsSync() 
        ? 'powershell.exe' 
        : 'cmd.exe';
    }
    return Platform.environment['SHELL'] ?? '/bin/bash';
  }
}