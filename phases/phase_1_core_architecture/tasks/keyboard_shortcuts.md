# P1T007: Keyboard Shortcut Manager

## Task Overview

**Task ID**: P1T007  
**Phase**: Phase 1 - Core Architecture Foundation  
**Dependencies**: P1T006 (Command System)  
**Estimated Hours**: 12 hours  
**Priority**: High  
**Status**: NEW

## Objective

Implement a comprehensive keyboard shortcut management system that handles key binding registration, conflict resolution, and customization, integrating with the command system for action execution.

## Architecture Alignment

This task supports the VSCode-like experience by:
- Providing customizable keyboard shortcuts
- Supporting multi-key sequences (chords)
- Enabling context-specific key bindings
- Allowing plugin-contributed shortcuts

## Requirements

### Functional Requirements

1. **Key Binding Registration**
   - Single key and key combination support
   - Multi-key sequences (e.g., Ctrl+K, Ctrl+C)
   - Platform-specific bindings
   - Context-aware bindings

2. **Conflict Resolution**
   - Detect conflicting bindings
   - Priority-based resolution
   - Shadow binding support
   - User override capability

3. **Customization**
   - User-defined shortcuts
   - Import/export configurations
   - Reset to defaults
   - Per-workspace settings

4. **Integration**
   - Command system integration
   - UI feedback for shortcuts
   - Shortcut hints in menus
   - Command palette integration

### Non-Functional Requirements

- **Performance**: <5ms key event processing
- **Memory**: Efficient key binding storage
- **Platform Support**: Windows, macOS, Linux
- **Accessibility**: Screen reader support

## API Design

### Keyboard Shortcut Core

```dart
// lib/core/keyboard/keyboard_manager.dart
class KeyboardManager implements IKeyboardService {
  final _bindings = <String, KeyBinding>{};
  final _contexts = <String, KeyContext>{};
  final _commandManager = ServiceLocator.get<ICommandService>();
  final _sequenceBuffer = KeySequenceBuffer();
  
  // Key binding registration
  void registerKeyBinding(KeyBinding binding) {
    final key = binding.toKey();
    
    if (_bindings.containsKey(key)) {
      _handleConflict(binding, _bindings[key]!);
    } else {
      _bindings[key] = binding;
    }
    
    _notifyBindingRegistered(binding);
  }
  
  void unregisterKeyBinding(String bindingId) {
    _bindings.removeWhere((_, binding) => binding.id == bindingId);
  }
  
  // Key event handling
  Future<bool> handleKeyEvent(RawKeyEvent event) async {
    if (event is! RawKeyDownEvent) return false;
    
    final context = _getCurrentContext();
    final keyCombo = KeyCombination.fromEvent(event);
    
    // Check for multi-key sequence
    if (_sequenceBuffer.isActive) {
      _sequenceBuffer.add(keyCombo);
      
      if (_sequenceBuffer.isComplete) {
        final sequence = _sequenceBuffer.getSequence();
        _sequenceBuffer.clear();
        return await _executeSequence(sequence, context);
      }
      
      return true; // Consumed for sequence
    }
    
    // Check for sequence start
    if (_isSequenceStart(keyCombo)) {
      _sequenceBuffer.start(keyCombo);
      return true;
    }
    
    // Execute single binding
    return await _executeSingleBinding(keyCombo, context);
  }
  
  // Binding execution
  Future<bool> _executeSingleBinding(
    KeyCombination keyCombo,
    KeyContext context,
  ) async {
    final binding = _findBinding(keyCombo, context);
    if (binding == null) return false;
    
    await _commandManager.executeCommand(
      binding.commandId,
      parameters: binding.parameters,
    );
    
    return true;
  }
  
  // Conflict resolution
  void _handleConflict(KeyBinding newBinding, KeyBinding existingBinding) {
    if (newBinding.priority > existingBinding.priority) {
      _bindings[newBinding.toKey()] = newBinding;
      _shadowedBindings.add(existingBinding);
    } else if (newBinding.priority == existingBinding.priority) {
      throw KeyBindingConflictException(
        'Key binding ${newBinding.toKey()} conflicts with ${existingBinding.id}',
      );
    }
  }
  
  // Customization
  Future<void> loadUserBindings(String configPath) async {
    final config = await _loadConfiguration(configPath);
    
    for (final binding in config.bindings) {
      registerKeyBinding(binding.copyWith(
        source: BindingSource.user,
        priority: BindingPriority.user,
      ));
    }
  }
  
  Future<void> saveUserBindings(String configPath) async {
    final userBindings = _bindings.values
        .where((b) => b.source == BindingSource.user)
        .toList();
    
    await _saveConfiguration(configPath, userBindings);
  }
  
  void resetToDefaults() {
    _bindings.removeWhere((_, b) => b.source == BindingSource.user);
    _loadDefaultBindings();
  }
}

// lib/core/keyboard/key_binding.dart
class KeyBinding {
  final String id;
  final String commandId;
  final KeyCombination keyCombination;
  final String? when; // Context expression
  final Map<String, dynamic> parameters;
  final BindingSource source;
  final BindingPriority priority;
  final String? description;
  
  const KeyBinding({
    required this.id,
    required this.commandId,
    required this.keyCombination,
    this.when,
    this.parameters = const {},
    this.source = BindingSource.default_,
    this.priority = BindingPriority.normal,
    this.description,
  });
  
  String toKey() => '${keyCombination.toKey()}:${when ?? "global"}';
  
  bool matchesContext(KeyContext context) {
    if (when == null) return true;
    return ContextEvaluator.evaluate(when!, context);
  }
}

// lib/core/keyboard/key_combination.dart
class KeyCombination {
  final LogicalKeyboardKey key;
  final bool ctrl;
  final bool alt;
  final bool shift;
  final bool meta;
  
  const KeyCombination({
    required this.key,
    this.ctrl = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });
  
  factory KeyCombination.fromEvent(RawKeyEvent event) {
    return KeyCombination(
      key: event.logicalKey,
      ctrl: event.isControlPressed,
      alt: event.isAltPressed,
      shift: event.isShiftPressed,
      meta: event.isMetaPressed,
    );
  }
  
  String toKey() {
    final parts = <String>[];
    if (ctrl) parts.add('Ctrl');
    if (alt) parts.add('Alt');
    if (shift) parts.add('Shift');
    if (meta) parts.add(Platform.isMacOS ? 'Cmd' : 'Meta');
    parts.add(_keyToString(key));
    return parts.join('+');
  }
  
  static KeyCombination? parse(String shortcut) {
    final parts = shortcut.split('+');
    if (parts.isEmpty) return null;
    
    var ctrl = false;
    var alt = false;
    var shift = false;
    var meta = false;
    
    for (final part in parts.sublist(0, parts.length - 1)) {
      switch (part.toLowerCase()) {
        case 'ctrl':
        case 'control':
          ctrl = true;
          break;
        case 'alt':
          alt = true;
          break;
        case 'shift':
          shift = true;
          break;
        case 'cmd':
        case 'meta':
          meta = true;
          break;
      }
    }
    
    final keyStr = parts.last;
    final key = _stringToKey(keyStr);
    if (key == null) return null;
    
    return KeyCombination(
      key: key,
      ctrl: ctrl,
      alt: alt,
      shift: shift,
      meta: meta,
    );
  }
}

// lib/core/keyboard/key_sequence.dart
class KeySequence {
  final List<KeyCombination> combinations;
  
  const KeySequence(this.combinations);
  
  String toKey() => combinations.map((c) => c.toKey()).join(', ');
  
  static KeySequence? parse(String sequence) {
    final parts = sequence.split(',').map((s) => s.trim()).toList();
    final combinations = <KeyCombination>[];
    
    for (final part in parts) {
      final combo = KeyCombination.parse(part);
      if (combo == null) return null;
      combinations.add(combo);
    }
    
    return KeySequence(combinations);
  }
}
```

### Platform-Specific Handling

```dart
// lib/core/keyboard/platform_bindings.dart
abstract class PlatformKeyBindings {
  static Map<String, String> getPlatformDefaults() {
    if (Platform.isMacOS) {
      return _macOSDefaults;
    } else if (Platform.isWindows) {
      return _windowsDefaults;
    } else {
      return _linuxDefaults;
    }
  }
  
  static const _macOSDefaults = {
    'file.save': 'Cmd+S',
    'file.open': 'Cmd+O',
    'edit.undo': 'Cmd+Z',
    'edit.redo': 'Cmd+Shift+Z',
    'edit.copy': 'Cmd+C',
    'edit.paste': 'Cmd+V',
    'edit.cut': 'Cmd+X',
    'command.palette': 'Cmd+Shift+P',
  };
  
  static const _windowsDefaults = {
    'file.save': 'Ctrl+S',
    'file.open': 'Ctrl+O',
    'edit.undo': 'Ctrl+Z',
    'edit.redo': 'Ctrl+Y',
    'edit.copy': 'Ctrl+C',
    'edit.paste': 'Ctrl+V',
    'edit.cut': 'Ctrl+X',
    'command.palette': 'Ctrl+Shift+P',
  };
  
  static const _linuxDefaults = _windowsDefaults;
}
```

## TDD Development Phases

### 1. **Analysis & Design** (1.5 hours)
   - [ ] Study VSCode keybinding system
   - [ ] Design key event flow
   - [ ] Plan conflict resolution strategy
   - [ ] Define testable acceptance criteria

### 2. **Test Design** (2.5 hours) - **TDD Phase**
   - [ ] Write failing tests for key binding registration
   - [ ] Write failing tests for key event handling
   - [ ] Write failing tests for conflict resolution
   - [ ] Write failing tests for key sequences
   - [ ] Write failing tests for context evaluation
   - [ ] Create mock key events and bindings
   - [ ] Validate 100% test coverage

### 3. **TDD Implementation** (6 hours)
   - [ ] **RED**: Create KeyBinding and KeyCombination classes
   - [ ] **GREEN**: Implement basic key binding registration
   - [ ] **RED-GREEN**: Add key event handling
   - [ ] **RED-GREEN**: Implement conflict resolution
   - [ ] **RED-GREEN**: Add key sequence support
   - [ ] **REFACTOR**: Optimize key lookup
   - [ ] **REFACTOR**: Improve platform handling

### 4. **Integration Testing** (1.5 hours)
   - [ ] Test with Command System integration
   - [ ] Platform-specific testing
   - [ ] Performance benchmarking
   - [ ] UI integration testing

### 5. **Documentation & Validation** (0.5 hours)
   - [ ] Create key binding configuration guide
   - [ ] Document platform differences
   - [ ] Validate acceptance criteria

## TDD Testing Strategy

### Test-First Development Approach

**Test Design Requirements** (RED Phase):

```dart
// test/unit/core/keyboard/keyboard_manager_test.dart

group('KeyboardManager Registration', () {
  late KeyboardManager keyboardManager;
  
  setUp(() {
    keyboardManager = KeyboardManager();
  });
  
  test('should register and retrieve key bindings', () {
    final binding = KeyBinding(
      id: 'test-binding',
      commandId: 'test.command',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      ),
    );
    
    keyboardManager.registerKeyBinding(binding);
    
    final registered = keyboardManager.getBinding('Ctrl+S');
    expect(registered, equals(binding));
  });
  
  test('should detect and handle conflicts', () {
    final binding1 = KeyBinding(
      id: 'binding1',
      commandId: 'command1',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      ),
      priority: BindingPriority.normal,
    );
    
    final binding2 = KeyBinding(
      id: 'binding2',
      commandId: 'command2',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      ),
      priority: BindingPriority.high,
    );
    
    keyboardManager.registerKeyBinding(binding1);
    keyboardManager.registerKeyBinding(binding2);
    
    final active = keyboardManager.getBinding('Ctrl+S');
    expect(active?.id, equals('binding2')); // Higher priority wins
    
    final shadowed = keyboardManager.getShadowedBindings('Ctrl+S');
    expect(shadowed, contains(binding1));
  });
});

group('KeyboardManager Event Handling', () {
  late KeyboardManager keyboardManager;
  late MockCommandManager commandManager;
  
  setUp(() {
    commandManager = MockCommandManager();
    ServiceLocator.registerSingleton<ICommandService>(commandManager);
    keyboardManager = KeyboardManager();
  });
  
  test('should execute command for matching key event', () async {
    keyboardManager.registerKeyBinding(KeyBinding(
      id: 'save-binding',
      commandId: 'file.save',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyS,
        ctrl: true,
      ),
    ));
    
    final event = MockRawKeyDownEvent(
      logicalKey: LogicalKeyboardKey.keyS,
      isControlPressed: true,
    );
    
    final handled = await keyboardManager.handleKeyEvent(event);
    
    expect(handled, isTrue);
    expect(commandManager.lastExecutedCommand, equals('file.save'));
  });
  
  test('should handle key sequences', () async {
    keyboardManager.registerKeySequence(KeySequenceBinding(
      id: 'comment-sequence',
      commandId: 'editor.commentLine',
      sequence: KeySequence([
        KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
        KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
      ]),
    ));
    
    // First key in sequence
    final event1 = MockRawKeyDownEvent(
      logicalKey: LogicalKeyboardKey.keyK,
      isControlPressed: true,
    );
    
    var handled = await keyboardManager.handleKeyEvent(event1);
    expect(handled, isTrue);
    expect(commandManager.lastExecutedCommand, isNull); // Not executed yet
    
    // Second key in sequence
    final event2 = MockRawKeyDownEvent(
      logicalKey: LogicalKeyboardKey.keyC,
      isControlPressed: true,
    );
    
    handled = await keyboardManager.handleKeyEvent(event2);
    expect(handled, isTrue);
    expect(commandManager.lastExecutedCommand, equals('editor.commentLine'));
  });
});

group('KeyboardManager Context Evaluation', () {
  late KeyboardManager keyboardManager;
  
  setUp(() {
    keyboardManager = KeyboardManager();
  });
  
  test('should evaluate context for conditional bindings', () {
    keyboardManager.registerKeyBinding(KeyBinding(
      id: 'editor-only',
      commandId: 'editor.format',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyF,
        alt: true,
        shift: true,
      ),
      when: 'editorFocus',
    ));
    
    keyboardManager.registerKeyBinding(KeyBinding(
      id: 'terminal-only',
      commandId: 'terminal.clear',
      keyCombination: KeyCombination(
        key: LogicalKeyboardKey.keyF,
        alt: true,
        shift: true,
      ),
      when: 'terminalFocus',
    ));
    
    // With editor context
    keyboardManager.setContext(KeyContext(
      {'editorFocus': true, 'terminalFocus': false},
    ));
    
    var binding = keyboardManager.getActiveBinding('Alt+Shift+F');
    expect(binding?.commandId, equals('editor.format'));
    
    // With terminal context
    keyboardManager.setContext(KeyContext(
      {'editorFocus': false, 'terminalFocus': true},
    ));
    
    binding = keyboardManager.getActiveBinding('Alt+Shift+F');
    expect(binding?.commandId, equals('terminal.clear'));
  });
});

group('KeyCombination Parsing', () {
  test('should parse key combination strings', () {
    final combo = KeyCombination.parse('Ctrl+Shift+S');
    
    expect(combo, isNotNull);
    expect(combo!.ctrl, isTrue);
    expect(combo.shift, isTrue);
    expect(combo.alt, isFalse);
    expect(combo.key, equals(LogicalKeyboardKey.keyS));
  });
  
  test('should handle platform-specific modifiers', () {
    final combo = KeyCombination.parse(
      Platform.isMacOS ? 'Cmd+S' : 'Ctrl+S',
    );
    
    expect(combo, isNotNull);
    if (Platform.isMacOS) {
      expect(combo!.meta, isTrue);
      expect(combo.ctrl, isFalse);
    } else {
      expect(combo!.ctrl, isTrue);
      expect(combo.meta, isFalse);
    }
  });
  
  test('should parse key sequences', () {
    final sequence = KeySequence.parse('Ctrl+K, Ctrl+C');
    
    expect(sequence, isNotNull);
    expect(sequence!.combinations, hasLength(2));
    expect(sequence.combinations[0].ctrl, isTrue);
    expect(sequence.combinations[0].key, equals(LogicalKeyboardKey.keyK));
    expect(sequence.combinations[1].ctrl, isTrue);
    expect(sequence.combinations[1].key, equals(LogicalKeyboardKey.keyC));
  });
});
```

## Acceptance Criteria

### Functional Acceptance Criteria

- [ ] **FAC001**: Key binding registration with conflict detection
- [ ] **FAC002**: Key event handling and command execution
- [ ] **FAC003**: Multi-key sequence support
- [ ] **FAC004**: Context-aware key bindings
- [ ] **FAC005**: Platform-specific defaults

### Quality Acceptance Criteria

- [ ] **QAC001**: >90% test coverage
- [ ] **QAC002**: Platform compatibility verified
- [ ] **QAC003**: Complete API documentation
- [ ] **QAC004**: Performance benchmarks met
- [ ] **QAC005**: Accessibility support implemented

### Performance Criteria

- [ ] Key event processing: <5ms
- [ ] Key binding lookup: <1ms
- [ ] Sequence detection: <2ms
- [ ] Memory: <500KB for 500 bindings

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Platform differences | High | High | Platform-specific testing |
| Key event conflicts with OS | Medium | Medium | Careful key selection |
| Performance with many bindings | Low | Low | Efficient lookup structures |

## Dependencies

### Technical Dependencies
- P1T006: Command System (for execution)
- Flutter framework key events
- Platform-specific APIs

### Knowledge Dependencies
- VSCode keybinding system
- Platform keyboard conventions
- Accessibility requirements

## Estimated Effort Breakdown

| Phase | Hours | Confidence |
|-------|-------|------------|
| Analysis & Design | 1.5h | High |
| Test Design | 2.5h | High |
| TDD Implementation | 6h | Medium |
| Integration Testing | 1.5h | High |
| Documentation | 0.5h | High |
| **Total** | **12h** | **Medium** |

## Success Metrics

- All shortcuts customizable by users
- <5ms key event processing
- Zero conflicts in default bindings
- >95% platform convention compliance
- Command palette shows shortcuts

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Owner**: Technical Lead  
**Review Status**: Draft