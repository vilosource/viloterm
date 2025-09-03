import 'dart:convert';
import 'package:flutter/services.dart';
import 'key_binding.dart';
import 'key_combination.dart';
import 'key_sequence.dart';
import 'key_context.dart';
import 'context_evaluator.dart';
import '../services/service_locator.dart';
import '../commands/command_executor.dart';
import '../commands/command_context.dart';

/// Manages keyboard shortcuts and key bindings for the application
///
/// The KeyboardManager provides a comprehensive keyboard shortcut system with
/// VSCode-like functionality including:
///
/// - Context-aware key bindings that respond to application state
/// - Multi-key sequences (chords) like "Ctrl+K, Ctrl+C"  
/// - Priority-based conflict resolution
/// - User customization via JSON configuration
/// - Integration with the Command System
///
/// ## Basic Usage
///
/// ```dart
/// final manager = KeyboardManager();
/// 
/// // Register a simple shortcut
/// manager.registerKeyBinding(KeyBinding(
///   id: 'copy',
///   commandId: 'edit.copy', 
///   keyCombination: KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
/// ));
///
/// // Handle key events
/// final handled = await manager.handleKeyEvent(rawKeyEvent);
/// ```
///
/// ## Context-Aware Bindings
///
/// ```dart
/// manager.registerKeyBinding(KeyBinding(
///   id: 'terminal.paste',
///   commandId: 'terminal.paste',
///   keyCombination: KeyCombination(key: LogicalKeyboardKey.keyV, ctrl: true),
///   when: 'terminalFocused && !readOnly',
/// ));
/// ```
///
/// ## Multi-Key Sequences
///
/// ```dart  
/// manager.registerKeySequence(KeySequenceBinding(
///   id: 'comment.toggle',
///   commandId: 'editor.toggleComment',
///   sequence: KeySequence([
///     KeyCombination(key: LogicalKeyboardKey.keyK, ctrl: true),
///     KeyCombination(key: LogicalKeyboardKey.keyC, ctrl: true),
///   ]),
/// ));
/// ```
class KeyboardManager {
  final Map<String, KeyBinding> _bindings = {};
  final Map<String, List<KeyBinding>> _shadowedBindings = {};
  final Map<String, KeySequenceBinding> _sequences = {};
  
  KeyContext _currentContext = KeyContext({});
  final List<KeyCombination> _sequenceBuffer = [];
  DateTime? _sequenceStartTime;
  String? _activeSequenceId;

  /// Register a key binding
  void registerKeyBinding(KeyBinding binding) {
    // Store by ID for easy lookup
    _bindings[binding.id] = binding;
  }

  /// Register multiple bindings at once
  void registerBindings(List<KeyBinding> bindings) {
    for (final binding in bindings) {
      registerKeyBinding(binding);
    }
  }

  /// Unregister multiple bindings at once
  void unregisterBindings(List<String> ids) {
    for (final id in ids) {
      unregisterBinding(id);
    }
  }

  /// Detect conflicts with an existing binding
  List<KeyBinding> detectConflicts(KeyBinding binding) {
    final conflicts = <KeyBinding>[];
    for (final existing in _bindings.values) {
      if (existing.id == binding.id) continue;
      if (existing.keyCombination != binding.keyCombination) continue;
      
      // Check if contexts overlap
      if (_contextsOverlap(existing.when, binding.when)) {
        conflicts.add(existing);
      }
    }
    return conflicts;
  }

  /// Check if two context expressions overlap
  bool _contextsOverlap(String? context1, String? context2) {
    // Both global
    if (context1 == null && context2 == null) return true;
    
    // One is global (overlaps with everything)
    if (context1 == null || context2 == null) return true;
    
    // If contexts are the same, they overlap
    if (context1 == context2) return true;
    
    // Check for mutually exclusive contexts
    // These are common patterns that are mutually exclusive
    final exclusivePairs = [
      ['editorFocus', 'terminalFocus'],
      ['editorTextFocus', 'terminalFocus'],
      ['editorReadonly', 'editorEditable'],
    ];
    
    for (final pair in exclusivePairs) {
      if ((context1 == pair[0] && context2 == pair[1]) ||
          (context1 == pair[1] && context2 == pair[0])) {
        return false;  // Mutually exclusive contexts don't overlap
      }
    }
    
    // For other contexts, assume they could potentially overlap
    // A more sophisticated implementation would parse and evaluate the expressions
    return true;
  }

  /// Resolve a binding for a given combination and context
  KeyBinding? resolveBinding(KeyCombination combination, KeyContext context) {
    final candidates = <KeyBinding>[];
    
    for (final binding in _bindings.values) {
      if (binding.keyCombination != combination) continue;
      if (!binding.matchesContext(context)) continue;
      candidates.add(binding);
    }
    
    if (candidates.isEmpty) return null;
    
    // Sort by priority and specificity
    candidates.sort((a, b) {
      // First by priority
      final priorityCompare = b.priority.value.compareTo(a.priority.value);
      if (priorityCompare != 0) return priorityCompare;
      
      // Then by source (user > extension > default > system)
      final sourceOrder = {
        BindingSource.user: 3,
        BindingSource.extension: 2,
        BindingSource.default_: 1,
        BindingSource.system: 0,
      };
      final sourceA = sourceOrder[a.source] ?? 0;
      final sourceB = sourceOrder[b.source] ?? 0;
      final sourceCompare = sourceB.compareTo(sourceA);
      if (sourceCompare != 0) return sourceCompare;
      
      // Then by context specificity (specific context > global)
      final aSpecific = a.when != null ? 1 : 0;
      final bSpecific = b.when != null ? 1 : 0;
      return bSpecific.compareTo(aSpecific);
    });
    
    return candidates.first;
  }

  /// Register a key sequence binding
  void registerKeySequence(KeySequenceBinding binding) {
    _sequences[binding.id] = binding;
  }
  
  /// Debug: Get sequence count
  int debugGetSequenceCount() => _sequences.length;

  /// Unregister a key binding by ID
  void unregisterKeyBinding(String bindingId) {
    _bindings.remove(bindingId);
    
    // Also remove from shadowed bindings
    for (final key in _shadowedBindings.keys.toList()) {
      _shadowedBindings[key]?.removeWhere((b) => b.id == bindingId);
      if (_shadowedBindings[key]?.isEmpty ?? false) {
        _shadowedBindings.remove(key);
      }
    }
  }

  /// Unregister a binding (alias for unregisterKeyBinding)
  void unregisterBinding(String bindingId) {
    unregisterKeyBinding(bindingId);
  }

  /// Get a binding by ID
  KeyBinding? getBinding(String id) {
    return _bindings[id];
  }

  /// Get bindings by command ID
  List<KeyBinding> getBindingsByCommand(String commandId) {
    return _bindings.values
        .where((b) => b.commandId == commandId)
        .toList();
  }

  /// Get the active binding for a key string considering context
  KeyBinding? getActiveBinding(String keyString) {
    // Try direct lookup first for performance
    final contextKey = '$keyString:${_currentContext.toString()}';
    final directMatch = _bindings[contextKey];
    if (directMatch?.matchesContext(_currentContext) == true) {
      return directMatch;
    }

    // Try context-specific bindings
    for (final binding in _bindings.values) {
      if (binding.keyCombination.toKey() == keyString &&
          binding.matchesContext(_currentContext)) {
        return binding;
      }
    }

    // Fall back to global bindings
    final globalKey = '$keyString:global';
    return _bindings[globalKey];
  }

  /// Get all registered bindings
  List<KeyBinding> getAllBindings() {
    return _bindings.values.toList();
  }

  /// Get shadowed bindings for a key
  List<KeyBinding> getShadowedBindings(String keyString) {
    final globalKey = '$keyString:global';
    return _shadowedBindings[globalKey] ?? [];
  }

  /// Set the current context
  void setContext(KeyContext context) {
    _currentContext = context;
  }

  /// Handle a key event
  Future<bool> handleKeyEvent(RawKeyEvent event) async {
    // Only handle key down events
    if (event is! RawKeyDownEvent) return false;

    final keyCombo = KeyCombination.fromEvent(event);
    
    // Check for active sequence
    if (_activeSequenceId != null) {
      return await _handleSequenceKey(keyCombo);
    }

    // Check if this starts a sequence
    final sequenceId = _findSequenceStart(keyCombo);
    if (sequenceId != null) {
      _startSequence(sequenceId, keyCombo);
      return true;
    }

    // Handle single key binding
    return await _handleSingleKey(keyCombo);
  }

  /// Load user bindings from JSON string
  Future<void> loadUserBindingsFromJson(String jsonString) async {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    final bindings = data['bindings'] as List;
    
    for (final bindingData in bindings) {
      final binding = KeyBinding.fromJson(bindingData as Map<String, dynamic>);
      registerKeyBinding(binding.copyWith(source: BindingSource.user));
    }
  }

  /// Save user bindings to JSON string
  Future<String> saveUserBindingsToJson() async {
    final userBindings = _bindings.values
        .where((b) => b.source == BindingSource.user)
        .map((b) => b.toJson())
        .toList();
    
    return jsonEncode({'bindings': userBindings});
  }

  /// Reset to default bindings
  void resetToDefaults() {
    _bindings.removeWhere((_, b) => b.source == BindingSource.user);
    _shadowedBindings.clear();
  }

  /// Check if a sequence is currently active
  bool get isSequenceActive => _activeSequenceId != null;

  /// Register a shortcut (convenience method)
  void registerShortcut(String keys, String description, Function() handler) {
    final combination = KeyCombination.parse(keys);
    if (combination == null) {
      throw ArgumentError('Invalid key combination: $keys');
    }
    final binding = KeyBinding(
      id: 'shortcut-${DateTime.now().millisecondsSinceEpoch}',
      commandId: 'custom.shortcut',
      keyCombination: combination,
      description: description,
    );
    registerKeyBinding(binding);
  }

  /// Unregister a shortcut by key combination
  void unregisterShortcut(String keys) {
    final combination = KeyCombination.parse(keys);
    if (combination == null) return;
    final keyString = combination.toKey();
    _bindings.removeWhere((key, _) => key.startsWith(keyString));
  }

  /// Get shortcuts as a map of key combinations to descriptions
  Map<String, String> getShortcuts() {
    final shortcuts = <String, String>{};
    for (final binding in _bindings.values) {
      shortcuts[binding.keyCombination.toKey()] = binding.description ?? binding.commandId;
    }
    return shortcuts;
  }

  /// Clear all bindings
  void clearAll() {
    _bindings.clear();
    _shadowedBindings.clear();
    _sequences.clear();
    _clearSequence();
  }

  /// Clear bindings (alias)
  void clearBindings() {
    clearAll();
  }

  /// Export bindings to JSON
  List<Map<String, dynamic>> exportToJson() {
    return _bindings.values.map((b) => b.toJson()).toList();
  }

  /// Import bindings from JSON
  void importFromJson(List<dynamic> json) {
    for (final item in json) {
      if (item is Map<String, dynamic>) {
        final binding = KeyBinding.fromJson(item);
        registerBinding(binding);
      }
    }
  }

  /// Register a binding (alternative name)
  void registerBinding(KeyBinding binding) {
    registerKeyBinding(binding);
  }

  /// Dispose resources
  void dispose() {
    clearAll();
    _currentContext = KeyContext({});
  }

  /// Execute command (wrapper for testing)
  Future<bool> executeCommand(String commandId, {Map<String, dynamic>? parameters}) async {
    try {
      final executor = ServiceLocator.instance.get<CommandExecutor>();
      final context = CommandContext(
        commandId: commandId,
        parameters: parameters ?? {},
        timestamp: DateTime.now(),
      );
      final result = await executor.execute(context);
      return result.success;
    } catch (e) {
      return false;
    }
  }

  /// Handle a single key combination
  Future<bool> _handleSingleKey(KeyCombination keyCombo) async {
    final matchingBinding = getActiveBinding(keyCombo.toKey());
    if (matchingBinding == null) return false;

    return await _executeBinding(matchingBinding);
  }

  /// Execute a key binding's command
  Future<bool> _executeBinding(KeyBinding binding) async {
    try {
      final executor = ServiceLocator.instance.get<CommandExecutor>();
      final context = CommandContext(
        commandId: binding.commandId,
        parameters: binding.parameters,
        timestamp: DateTime.now(),
      );
      final result = await executor.execute(context);
      return result.success;
    } catch (e) {
      return true; // Still consumed the event
    }
  }

  /// Handle a key in an active sequence
  Future<bool> _handleSequenceKey(KeyCombination keyCombo) async {
    final sequence = _sequences[_activeSequenceId];
    if (sequence == null) {
      _clearSequence();
      return false;
    }

    _sequenceBuffer.add(keyCombo);

    // Check for timeout
    if (_isSequenceTimedOut(sequence)) {
      _clearSequence();
      return false;
    }

    // Check if sequence is complete
    if (sequence.sequence.matches(_sequenceBuffer)) {
      final success = await _executeSequence(sequence);
      _clearSequence();
      return success;
    }

    // Check if current buffer is still a valid prefix
    if (!sequence.sequence.isPrefix(_sequenceBuffer)) {
      _clearSequence();
      return false; // Invalid sequence, don't consume
    }

    return true; // Valid prefix, consume the event
  }

  /// Check if the current sequence has timed out
  bool _isSequenceTimedOut(KeySequenceBinding sequence) {
    if (_sequenceStartTime == null || sequence.timeoutMs == null) {
      return false;
    }
    final elapsed = DateTime.now().difference(_sequenceStartTime!).inMilliseconds;
    return elapsed > sequence.timeoutMs!;
  }

  /// Execute a sequence binding's command
  Future<bool> _executeSequence(KeySequenceBinding sequence) async {
    try {
      final executor = ServiceLocator.instance.get<CommandExecutor>();
      final context = CommandContext(
        commandId: sequence.commandId,
        parameters: sequence.parameters,
        timestamp: DateTime.now(),
      );
      final result = await executor.execute(context);
      return result.success;
    } catch (e) {
      return true; // Still consumed the event
    }
  }

  /// Find a sequence that starts with the given key combination
  String? _findSequenceStart(KeyCombination keyCombo) {
    // Check if any registered sequence starts with this key
    for (final entry in _sequences.entries) {
      if (entry.value.sequence.combinations.isNotEmpty) {
        final firstCombo = entry.value.sequence.combinations.first;
        // Check if combinations match
        if (firstCombo.key == keyCombo.key &&
            firstCombo.ctrl == keyCombo.ctrl &&
            firstCombo.alt == keyCombo.alt &&
            firstCombo.shift == keyCombo.shift &&
            firstCombo.meta == keyCombo.meta) {
          // Check if it's a single-key sequence that completes immediately
          if (entry.value.sequence.combinations.length == 1) {
            // Execute immediately but don't start sequence mode
            _executeSequence(entry.value);
            return null;
          }
          return entry.key;
        }
      }
    }
    return null;
  }

  /// Start a key sequence
  void _startSequence(String sequenceId, KeyCombination firstKey) {
    _activeSequenceId = sequenceId;
    _sequenceStartTime = DateTime.now();
    _sequenceBuffer.clear();
    _sequenceBuffer.add(firstKey);
    
    // Set up timeout if specified
    final sequence = _sequences[sequenceId];
    if (sequence != null && sequence.timeoutMs != null) {
      Future.delayed(Duration(milliseconds: sequence.timeoutMs!), () {
        // Only clear if this sequence is still active
        if (_activeSequenceId == sequenceId) {
          _clearSequence();
        }
      });
    }
  }

  /// Clear the active sequence
  void _clearSequence() {
    _activeSequenceId = null;
    _sequenceStartTime = null;
    _sequenceBuffer.clear();
  }

  /// Add a binding to the shadowed list
  void _addShadowedBinding(String key, KeyBinding binding) {
    _shadowedBindings.putIfAbsent(key, () => []).add(binding);
  }
}

/// Represents a key sequence binding
class KeySequenceBinding {
  final String id;
  final String commandId;
  final KeySequence sequence;
  final Map<String, dynamic> parameters;
  final int? timeoutMs;

  const KeySequenceBinding({
    required this.id,
    required this.commandId,
    required this.sequence,
    this.parameters = const {},
    this.timeoutMs,
  });
}

/// Exception thrown when key bindings conflict
class KeyBindingConflictException implements Exception {
  final String message;
  
  const KeyBindingConflictException(this.message);
  
  @override
  String toString() => 'KeyBindingConflictException: $message';
}

/// Exception thrown when a key binding is invalid
class InvalidKeyBindingException implements Exception {
  final String message;
  
  const InvalidKeyBindingException(this.message);
  
  @override
  String toString() => 'InvalidKeyBindingException: $message';
}

/// Exception thrown when a context expression is invalid
class InvalidContextExpressionException implements Exception {
  final String message;
  
  const InvalidContextExpressionException(this.message);
  
  @override
  String toString() => 'InvalidContextExpressionException: $message';
}