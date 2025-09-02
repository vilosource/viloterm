import 'dart:async';
import 'package:viloterm/core/content/models/content_state.dart';
import 'package:viloterm/core/models/tab_model.dart';

/// Abstract base class for content controllers
abstract class ContentController<T> {
  final TabModel tab;
  final _stateChanges = StreamController<ContentState>.broadcast();
  final _contentChanges = StreamController<T>.broadcast();

  ContentController(this.tab);

  /// State management
  ContentState get state;
  Stream<ContentState> get stateChanges => _stateChanges.stream;

  /// Content access
  T get content;
  Stream<T> get contentChanges => _contentChanges.stream;

  /// Lifecycle
  Future<void> initialize();
  Future<void> activate();
  Future<void> deactivate();
  Future<void> dispose() async {
    await _stateChanges.close();
    await _contentChanges.close();
  }

  /// Operations
  Future<void> save();
  Future<void> reload();
  Future<void> undo();
  Future<void> redo();

  /// Validation
  bool get hasUnsavedChanges;
  bool get canSave;
  bool get canUndo;
  bool get canRedo;

  /// Protected methods for subclasses
  void notifyStateChange(ContentState newState) {
    if (!_stateChanges.isClosed) {
      _stateChanges.add(newState);
    }
  }

  void notifyContentChange(T newContent) {
    if (!_contentChanges.isClosed) {
      _contentChanges.add(newContent);
    }
  }
}