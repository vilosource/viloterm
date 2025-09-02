import '../keyboard/keyboard_manager.dart';

/// Wrapper for keyboard shortcut management
/// This provides a service-level interface to the keyboard manager
class KeyboardShortcutManager {
  final KeyboardManager _keyboardManager;
  
  KeyboardShortcutManager() : _keyboardManager = KeyboardManager();
  
  /// Registers a keyboard shortcut
  void registerShortcut(String keys, String description, Function() handler) {
    _keyboardManager.registerShortcut(keys, description, handler);
  }
  
  /// Unregisters a keyboard shortcut
  void unregisterShortcut(String keys) {
    _keyboardManager.unregisterShortcut(keys);
  }
  
  /// Gets all registered shortcuts
  Map<String, String> getShortcuts() {
    return _keyboardManager.getShortcuts();
  }
  
  /// Clears all shortcuts
  void clearAll() {
    _keyboardManager.clearAll();
  }
  
  /// Disposes the manager
  void dispose() {
    _keyboardManager.dispose();
  }
}