# ViloTerm Keyboard System Documentation

## Overview

The ViloTerm Keyboard System provides a comprehensive, VSCode-inspired keyboard shortcut management system with support for:

- **Single key combinations** with modifiers (Ctrl, Alt, Shift, Meta/Cmd)
- **Multi-key sequences** (e.g., Ctrl+K, Ctrl+C for commenting)
- **Context-aware bindings** that respond to application state
- **Conflict resolution** with priority-based handling
- **JSON configuration** for import/export and customization

## Architecture

### Core Components

#### 1. KeyCombination
Represents a single key press with optional modifiers.

```dart
final combo = KeyCombination(
  key: LogicalKeyboardKey.keyS,
  ctrl: true,
  shift: false,
);
// Represents: Ctrl+S
```

**Features:**
- Cross-platform modifier handling (Cmd on macOS, Ctrl on others)
- String parsing and formatting
- Direct creation from RawKeyEvent

#### 2. KeyBinding
Maps a key combination to a command with optional context conditions.

```dart
final binding = KeyBinding(
  id: 'file.save',
  commandId: 'editor.save',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.keyS, ctrl: true),
  when: 'editorFocus && !readOnly',
  parameters: {'autoFormat': true},
  priority: BindingPriority.normal,
  source: BindingSource.user,
);
```

**Properties:**
- `id`: Unique identifier for the binding
- `commandId`: Command to execute when triggered
- `keyCombination`: The key combination that triggers this binding
- `when`: Optional context expression for conditional activation
- `parameters`: Optional parameters to pass to the command
- `priority`: Resolution priority (low, normal, high, critical)
- `source`: Origin of binding (default, user, extension, system)

#### 3. KeySequence
Represents a sequence of key combinations that must be pressed in order.

```dart
final sequence = KeySequence([
  KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
  KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
]);
// Represents: Ctrl+K, Ctrl+C
```

**Features:**
- Support for up to 10 keys in sequence
- Prefix matching for partial sequences
- Timeout support for sequence cancellation

#### 4. KeyboardManager
Central manager for all keyboard shortcuts and bindings.

```dart
final manager = KeyboardManager();

// Register a binding
manager.registerBinding(binding);

// Handle key events
await manager.handleKeyEvent(rawKeyEvent);

// Set context
manager.setContext(KeyContext({
  'editorFocus': true,
  'terminalFocus': false,
}));
```

## Context System

### KeyContext
Manages the current application state for context-aware bindings.

```dart
final context = KeyContext({
  'editorFocus': true,
  'terminalFocus': false,
  'readOnly': false,
  'languageId': 'dart',
});
```

### Context Expressions
The `when` clause supports logical expressions:

- **Simple conditions**: `'editorFocus'`
- **Negation**: `'!readOnly'`
- **AND operations**: `'editorFocus && !readOnly'`
- **OR operations**: `'editorFocus || terminalFocus'`
- **Complex expressions**: `'editorFocus && !readOnly && languageId == "dart"'`

## Conflict Resolution

When multiple bindings match the same key combination, the system resolves conflicts based on:

1. **Context Specificity**: More specific contexts override global bindings
2. **Priority Level**: Higher priority bindings override lower priority ones
   - critical > high > normal > low
3. **Source Priority**: User bindings override defaults
   - user > extension > default > system

## Key Sequences

Multi-key sequences allow complex shortcuts like those in VSCode:

```dart
final sequenceBinding = KeySequenceBinding(
  id: 'comment.line',
  commandId: 'editor.commentLine',
  sequence: KeySequence([
    KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
    KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
  ]),
  timeoutMs: 2000, // Optional timeout in milliseconds
);

manager.registerKeySequence(sequenceBinding);
```

**Features:**
- Automatic timeout cancellation
- Wrong key cancellation
- Visual feedback support (via `isSequenceActive` property)

## Integration with Command System

The keyboard system integrates seamlessly with the Command System:

```dart
// Register command
commandRegistry.register(SaveCommand());

// Register keyboard binding
keyboardManager.registerBinding(KeyBinding(
  id: 'file.save.binding',
  commandId: 'file.save',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.keyS, ctrl: true),
));

// Key press automatically executes command
```

## Configuration

### Export/Import Bindings

```dart
// Export current bindings to JSON
final json = manager.exportToJson();
// Returns: [
//   {
//     "id": "file.save",
//     "commandId": "editor.save",
//     "keyCombination": "Ctrl+S",
//     "when": "editorFocus",
//     "priority": "normal",
//     "source": "user"
//   },
//   ...
// ]

// Import bindings from JSON
manager.importFromJson(json);
```

### User Customization

```dart
// Load user-specific bindings
await manager.loadUserBindingsFromJson(userConfigJson);

// Save user bindings
final userJson = await manager.saveUserBindingsToJson();

// Reset to defaults
manager.resetToDefaults();
```

## Common Patterns

### Platform-Specific Shortcuts

```dart
final saveBinding = KeyBinding(
  id: 'file.save',
  commandId: 'file.save',
  keyCombination: KeyCombination(
    key: LogicalKeyboardKey.keyS,
    meta: Platform.isMacOS,  // Cmd on Mac
    ctrl: !Platform.isMacOS, // Ctrl on Windows/Linux
  ),
);
```

### Contextual Command Palette

```dart
// Different shortcuts for same key in different contexts
manager.registerBinding(KeyBinding(
  id: 'editor.format',
  commandId: 'editor.formatDocument',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.keyF, alt: true, shift: true),
  when: 'editorFocus',
));

manager.registerBinding(KeyBinding(
  id: 'terminal.clear',
  commandId: 'terminal.clearScreen',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.keyF, alt: true, shift: true),
  when: 'terminalFocus',
));
```

### Vim Mode Bindings

```dart
// Normal mode bindings
manager.registerBinding(KeyBinding(
  id: 'vim.delete',
  commandId: 'vim.deleteLine',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.keyD),
  when: 'vimMode == "normal"',
));

// Insert mode escape
manager.registerBinding(KeyBinding(
  id: 'vim.escape',
  commandId: 'vim.exitInsertMode',
  keyCombination: KeyCombination(key: LogicalKeyboardKey.escape),
  when: 'vimMode == "insert"',
));
```

## Testing

The keyboard system includes comprehensive test coverage:

- **Unit Tests**: 80+ tests covering all components
- **Integration Tests**: Testing with Command System
- **Mock Support**: Test helpers for simulating key events

```dart
// Test helper for simulating key events
final event = RawKeyDownEvent(
  data: MockRawKeyEventData(
    logicalKey: LogicalKeyboardKey.keyS,
    isControlPressed: true,
  ),
);

final handled = await manager.handleKeyEvent(event);
expect(handled, isTrue);
```

## Best Practices

1. **Use descriptive IDs**: `'file.save'` instead of `'binding1'`
2. **Document complex contexts**: Add comments for complex `when` expressions
3. **Provide fallbacks**: Register global bindings as defaults
4. **Test with conflicts**: Ensure priority resolution works as expected
5. **Use parameters wisely**: Pass configuration through binding parameters
6. **Handle sequences carefully**: Provide visual feedback for active sequences
7. **Consider accessibility**: Ensure all features are keyboard accessible

## Troubleshooting

### Common Issues

**Binding not triggering:**
- Check context matches current state
- Verify no higher priority binding is shadowing
- Ensure command is registered

**Sequence timing out:**
- Increase timeout duration
- Provide visual feedback for active sequences
- Consider simpler key combinations

**Platform-specific issues:**
- Use platform-aware modifiers (Meta vs Ctrl)
- Test on all target platforms
- Provide platform-specific defaults

## Future Enhancements

- **Chord support**: Multiple keys pressed simultaneously
- **Macro recording**: Record and replay key sequences
- **Gesture integration**: Combine with mouse/touch gestures
- **AI suggestions**: Smart shortcut recommendations
- **Conflict detection UI**: Visual conflict resolution tool