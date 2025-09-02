import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/services/keyboard_shortcut_manager.dart';

void main() {
  group('KeyboardShortcutManager', () {
    late KeyboardShortcutManager manager;
    
    setUp(() {
      manager = KeyboardShortcutManager();
    });
    
    tearDown(() {
      manager.dispose();
    });
    
    test('should register and retrieve shortcuts', () {
      var wasCalled = false;
      
      manager.registerShortcut('ctrl+s', 'Save', () {
        wasCalled = true;
      });
      
      final shortcuts = manager.getShortcuts();
      expect(shortcuts['ctrl+s'], 'Save');
    });
    
    test('should unregister shortcuts', () {
      manager.registerShortcut('ctrl+s', 'Save', () {});
      manager.unregisterShortcut('ctrl+s');
      
      final shortcuts = manager.getShortcuts();
      expect(shortcuts.containsKey('ctrl+s'), false);
    });
    
    test('should clear all shortcuts', () {
      manager.registerShortcut('ctrl+s', 'Save', () {});
      manager.registerShortcut('ctrl+o', 'Open', () {});
      
      manager.clearAll();
      
      final shortcuts = manager.getShortcuts();
      expect(shortcuts.isEmpty, true);
    });
    
    test('should handle multiple shortcuts', () {
      manager.registerShortcut('ctrl+s', 'Save', () {});
      manager.registerShortcut('ctrl+o', 'Open', () {});
      manager.registerShortcut('ctrl+n', 'New', () {});
      
      final shortcuts = manager.getShortcuts();
      expect(shortcuts.length, 3);
      expect(shortcuts['ctrl+s'], 'Save');
      expect(shortcuts['ctrl+o'], 'Open');
      expect(shortcuts['ctrl+n'], 'New');
    });
  });
}