# Keyboard Shortcut Manager

A comprehensive keyboard shortcut system for the ViloTerm application, providing VSCode-like keyboard binding functionality with context-aware shortcuts, multi-key sequences, and user customization.

## Architecture Overview

The keyboard shortcut system consists of several core components:

### Core Components

1. **KeyCombination** - Represents a single key with modifiers (Ctrl, Alt, Shift, Meta)
2. **KeySequence** - Handles multi-key sequences like "Ctrl+K, Ctrl+C"
3. **KeyBinding** - Maps key combinations to commands with context conditions
4. **KeyContext** - Provides context variables for conditional key bindings
5. **ContextEvaluator** - Boolean expression parser for context conditions
6. **KeyboardManager** - Main orchestrator that handles all keyboard events

### Key Features

- **Context-Aware Bindings**: Key bindings can be conditional based on application state
- **Multi-Key Sequences**: Support for chord shortcuts like VSCode's "Ctrl+K, Ctrl+C"
- **Priority System**: Conflict resolution based on binding priorities (user > high > normal > low)
- **User Customization**: JSON-based configuration for user-defined shortcuts
- **Platform Support**: Cross-platform key handling with proper modifier key mapping
- **Integration**: Seamless integration with the Command System

## Usage Examples

### Basic Key Binding Registration

```dart
final manager = KeyboardManager();

// Simple key binding
final binding = KeyBinding(
  id: 'copy',
  commandId: 'edit.copy',
  keyCombination: KeyCombination(
    key: LogicalKeyboardKey.keyC,
    ctrl: true,
  ),
);
manager.registerKeyBinding(binding);

// Context-aware binding
final contextBinding = KeyBinding(
  id: 'terminal.paste',
  commandId: 'terminal.paste',
  keyCombination: KeyCombination(
    key: LogicalKeyboardKey.keyV,
    ctrl: true,
  ),
  when: 'terminalFocused && !readOnly',
);
manager.registerKeyBinding(contextBinding);
```

### Multi-Key Sequences

```dart
// VSCode-style command palette: Ctrl+Shift+P
final commandPalette = KeyBinding(
  id: 'command.palette',
  commandId: 'workbench.showCommands',
  keyCombination: KeyCombination(
    key: LogicalKeyboardKey.keyP,
    ctrl: true,
    shift: true,
  ),
);

// Multi-key sequence: Ctrl+K, Ctrl+C (comment line)
final commentSequence = KeySequenceBinding(
  id: 'comment.toggle',
  commandId: 'editor.toggleComment',
  sequence: KeySequence([
    KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
    KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
  ]),
  timeoutMs: 5000,
);
manager.registerKeySequence(commentSequence);
```

### Context Management

```dart
final context = KeyContext({
  'terminalFocused': true,
  'readOnly': false,
  'hasSelection': true,
  'lineCount': 42,
});

manager.setContext(context);

// Context expressions support:
// - Boolean: "terminalFocused"
// - Equality: "mode == 'insert'"
// - Comparison: "lineCount > 100"
// - Logic: "terminalFocused && !readOnly"
// - Grouping: "(hasSelection || clipboardHasContent) && !readOnly"
```

### Event Handling

```dart
// In your Flutter widget
@override
Widget build(BuildContext context) {
  return RawKeyboardListener(
    focusNode: _focusNode,
    onKey: (RawKeyEvent event) async {
      final handled = await keyboardManager.handleKeyEvent(event);
      if (!handled) {
        // Let other handlers process the event
      }
    },
    child: YourWidget(),
  );
}
```

## File Structure

```
lib/core/keyboard/
├── README.md                 # This documentation
├── keyboard_manager.dart     # Main orchestrator
├── key_combination.dart      # Single key + modifiers
├── key_sequence.dart         # Multi-key sequences  
├── key_binding.dart          # Key-to-command mapping
├── key_context.dart          # Context variables
└── context_evaluator.dart    # Boolean expression parser
```

## Context Expression Syntax

The context evaluator supports a rich expression language:

### Variables
- Variable names: alphanumeric + underscore
- Boolean context: `terminalFocused`, `hasSelection`
- String context: `mode`, `currentFile`
- Numeric context: `lineCount`, `columnIndex`

### Operators
- Logical: `&&` (AND), `||` (OR), `!` (NOT)
- Equality: `==`, `!=`
- Comparison: `<`, `<=`, `>`, `>=` (for numbers)
- Grouping: `()` for precedence

### Examples
```
terminalFocused
!readOnly
mode == "insert"
lineCount > 100
terminalFocused && !readOnly
(hasSelection || clipboardHasContent) && editable
```

## Priority System

Key binding conflicts are resolved using priority levels:

1. **User** (30): User-defined shortcuts (highest priority)
2. **High** (20): Important system shortcuts
3. **Normal** (10): Standard shortcuts (default)
4. **Low** (0): Fallback shortcuts

When conflicts occur:
- Higher priority bindings shadow lower ones
- Same priority bindings throw `KeyBindingConflictException`
- Shadowed bindings are preserved and can be retrieved

## JSON Configuration

User customizations can be saved/loaded via JSON:

```json
{
  "bindings": [
    {
      "id": "custom.save",
      "commandId": "file.save",
      "key": "Ctrl+S",
      "when": "!readOnly",
      "description": "Save current file"
    },
    {
      "id": "custom.sequence",
      "commandId": "editor.format",
      "key": "Ctrl+K, Ctrl+F",
      "description": "Format document"
    }
  ]
}
```

## Integration with Command System

The keyboard manager integrates seamlessly with the Command System:

```dart
// Commands are executed via CommandExecutor
final context = CommandContext(
  commandId: binding.commandId,
  parameters: binding.parameters,
  timestamp: DateTime.now(),
);
final result = await executor.execute(context);
```

## Performance Considerations

- **Direct Lookups**: Context-aware bindings use optimized lookup strategies
- **Sequence Buffering**: Multi-key sequences use efficient prefix matching  
- **Timeout Handling**: Configurable timeouts prevent stuck sequences
- **Memory Efficient**: Shadowed bindings stored separately to minimize memory usage

## Testing

Comprehensive test coverage includes:
- Unit tests for all core components
- Integration tests for key event handling
- Performance tests for large binding sets
- Context expression parsing validation
- Sequence timeout and prefix matching

## Error Handling

The system provides specific exceptions:
- `KeyBindingConflictException`: When bindings conflict at same priority
- `InvalidKeyBindingException`: When key combinations are invalid
- `InvalidContextExpressionException`: When context expressions are malformed
- `ContextEvaluationException`: When context evaluation fails

## Platform Notes

### macOS
- `Meta` key maps to `Cmd` key
- `Ctrl` key maps to `Control` key

### Windows/Linux  
- `Meta` key maps to `Windows`/`Super` key
- `Ctrl` key maps to `Control` key

Platform-specific shortcuts are automatically handled by the key combination parser.