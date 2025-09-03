import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';

void main() {
  group('KeyboardManager', () {
    late KeyboardManager manager;

    setUp(() {
      manager = KeyboardManager();
    });

    tearDown(() {
      manager.dispose();
    });

    group('registration', () {
      test('should register a key binding', () {
        final binding = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding);

        expect(manager.getBinding('test.save'), equals(binding));
        expect(manager.getAllBindings(), contains(binding));
      });

      test('should register multiple bindings', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        final binding2 = KeyBinding(
          id: 'test.open',
          commandId: 'editor.open',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyO,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding1);
        manager.registerBinding(binding2);

        expect(manager.getAllBindings(), hasLength(2));
        expect(manager.getAllBindings(), contains(binding1));
        expect(manager.getAllBindings(), contains(binding2));
      });

      test('should unregister a binding by id', () {
        final binding = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding);
        expect(manager.getAllBindings(), contains(binding));

        manager.unregisterBinding('test.save');
        expect(manager.getAllBindings(), isEmpty);
        expect(manager.getBinding('test.save'), isNull);
      });

      test('should clear all bindings', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        final binding2 = KeyBinding(
          id: 'test.open',
          commandId: 'editor.open',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyO,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding1);
        manager.registerBinding(binding2);
        expect(manager.getAllBindings(), hasLength(2));

        manager.clearBindings();
        expect(manager.getAllBindings(), isEmpty);
      });

      test('should replace existing binding with same id', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        final binding2 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.saveAll',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
            shift: true,
          ),
        );

        manager.registerBinding(binding1);
        manager.registerBinding(binding2);

        expect(manager.getAllBindings(), hasLength(1));
        expect(manager.getBinding('test.save'), equals(binding2));
      });
    });

    group('conflict detection', () {
      test('should detect conflicting bindings in same context', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        final binding2 = KeyBinding(
          id: 'test.saveAs',
          commandId: 'editor.saveAs',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding1);
        
        final conflicts = manager.detectConflicts(binding2);
        expect(conflicts, hasLength(1));
        expect(conflicts.first, equals(binding1));
      });

      test('should not detect conflicts for different key combinations', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
        );

        final binding2 = KeyBinding(
          id: 'test.open',
          commandId: 'editor.open',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyO,
            ctrl: true,
          ),
        );

        manager.registerBinding(binding1);
        
        final conflicts = manager.detectConflicts(binding2);
        expect(conflicts, isEmpty);
      });

      test('should not detect conflicts for different contexts', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'editorFocus',
        );

        final binding2 = KeyBinding(
          id: 'terminal.save',
          commandId: 'terminal.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'terminalFocus',
        );

        manager.registerBinding(binding1);
        
        final conflicts = manager.detectConflicts(binding2);
        expect(conflicts, isEmpty);
      });

      test('should detect conflicts in overlapping contexts', () {
        final binding1 = KeyBinding(
          id: 'test.save',
          commandId: 'editor.save',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          // Global context (no when clause)
        );

        final binding2 = KeyBinding(
          id: 'test.saveAs',
          commandId: 'editor.saveAs',
          keyCombination: KeyCombination(
            key: LogicalKeyboardKey.keyS,
            ctrl: true,
          ),
          when: 'editorFocus',
        );

        manager.registerBinding(binding1);
        
        final conflicts = manager.detectConflicts(binding2);
        expect(conflicts, hasLength(1));
        expect(conflicts.first, equals(binding1));
      });
    });

    group('export and import', () {
      test('should export bindings to JSON', () {
        final bindings = [
          KeyBinding(
            id: 'test.save',
            commandId: 'editor.save',
            keyCombination: KeyCombination(
              key: LogicalKeyboardKey.keyS,
              ctrl: true,
            ),
            when: 'editorFocus',
            source: BindingSource.user,
            priority: BindingPriority.high,
          ),
          KeyBinding(
            id: 'test.open',
            commandId: 'editor.open',
            keyCombination: KeyCombination(
              key: LogicalKeyboardKey.keyO,
              ctrl: true,
            ),
          ),
        ];

        manager.registerBindings(bindings);
        final json = manager.exportToJson();

        expect(json, isA<List>());
        expect(json, hasLength(2));
        expect(json[0]['id'], equals('test.save'));
        expect(json[0]['commandId'], equals('editor.save'));
        expect(json[0]['keyCombination'], equals('Ctrl+S'));
        expect(json[0]['when'], equals('editorFocus'));
        expect(json[0]['source'], equals('user'));
        expect(json[0]['priority'], equals('high'));
      });

      test('should import bindings from JSON', () {
        final json = [
          {
            'id': 'test.save',
            'commandId': 'editor.save',
            'keyCombination': 'Ctrl+S',
            'when': 'editorFocus',
            'source': 'user',
            'priority': 'high',
          },
          {
            'id': 'test.open',
            'commandId': 'editor.open',
            'keyCombination': 'Ctrl+O',
          },
        ];

        manager.importFromJson(json);
        
        expect(manager.getAllBindings(), hasLength(2));
        
        final saveBinding = manager.getBinding('test.save');
        expect(saveBinding, isNotNull);
        expect(saveBinding!.commandId, equals('editor.save'));
        expect(saveBinding.keyCombination.toKey(), equals('Ctrl+S'));
        expect(saveBinding.when, equals('editorFocus'));
        expect(saveBinding.source, equals(BindingSource.user));
        expect(saveBinding.priority, equals(BindingPriority.high));
      });
    });
  });
}