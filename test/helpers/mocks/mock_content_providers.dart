import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:viloterm/core/content/content_provider.dart';
import 'package:viloterm/core/content/content_controller.dart';
import 'package:viloterm/core/content/stateful_content_provider.dart';
import 'package:viloterm/core/content/content_capabilities.dart';
import 'package:viloterm/core/content/models/content_state.dart';
import 'package:viloterm/core/content/models/search_models.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/plugins/plugin.dart';

// Mock BuildContext for testing
class MockBuildContext extends BuildContext {
  @override
  bool get debugDoingBuild => false;

  @override
  InheritedWidget dependOnInheritedElement(InheritedElement ancestor, {Object? aspect}) {
    throw UnimplementedError();
  }

  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({Object? aspect}) {
    return null;
  }

  @override
  DiagnosticsNode describeElement(String name, {DiagnosticsTreeStyle? style}) {
    throw UnimplementedError();
  }

  @override
  DiagnosticsNode describeOwnershipChain(String name) {
    throw UnimplementedError();
  }

  @override
  List<DiagnosticsNode> describeMissingAncestor({required Type expectedAncestorType}) {
    throw UnimplementedError();
  }

  @override
  DiagnosticsNode describeWidget(String name, {DiagnosticsTreeStyle? style}) {
    throw UnimplementedError();
  }

  @override
  T? findAncestorRenderObjectOfType<T extends RenderObject>() {
    return null;
  }

  @override
  T? findAncestorStateOfType<T extends State<StatefulWidget>>() {
    return null;
  }

  @override
  T? findAncestorWidgetOfExactType<T extends Widget>() {
    return null;
  }

  @override
  RenderObject? findRenderObject() {
    return null;
  }

  @override
  T? findRootAncestorStateOfType<T extends State<StatefulWidget>>() {
    return null;
  }

  @override
  InheritedElement? getElementForInheritedWidgetOfExactType<T extends InheritedWidget>() {
    return null;
  }

  @override
  T? getInheritedWidgetOfExactType<T extends InheritedWidget>() {
    return null;
  }

  @override
  bool get mounted => true;

  @override
  Widget get widget => Container();

  @override
  BuildOwner? get owner => null;

  @override
  Size? get size => null;

  @override
  void visitAncestorElements(ConditionalElementVisitor visitor) {}

  @override
  void visitChildElements(ElementVisitor visitor) {}

  @override
  void dispatchNotification(Notification notification) {}
}

// Mock Content Provider
class MockContentProvider extends ContentProvider {
  @override
  final String providerId;
  
  @override
  final String displayName;
  
  @override
  final IconData icon;
  
  @override
  List<String> supportedFileExtensions = [];
  
  @override
  List<String> supportedMimeTypes = [];
  
  @override
  ContentCapabilities capabilities = const ContentCapabilities();

  String? lastSavedContent;
  String? lastSavedPath;
  int reloadCount = 0;

  final _contentChanges = StreamController<ContentChangedEvent>.broadcast();
  final _saveStateChanges = StreamController<bool>.broadcast();
  final _focusChanges = StreamController<FocusEvent>.broadcast();
  final _errors = StreamController<ContentError>.broadcast();

  Stream<ContentChangedEvent> get contentChanges => _contentChanges.stream;
  Stream<bool> get saveStateChanges => _saveStateChanges.stream;
  Stream<FocusEvent> get focusChanges => _focusChanges.stream;
  Stream<ContentError> get errors => _errors.stream;

  MockContentProvider({
    required this.providerId,
    required this.displayName,
    required this.icon,
  });

  @override
  String get id => providerId;

  @override
  String get name => displayName;

  @override
  String get version => '1.0.0';

  @override
  List<String> get dependencies => [];

  @override
  PluginMetadata get metadata => PluginMetadata(
    author: 'Test',
    description: 'Mock content provider for testing',
  );

  @override
  Future<void> initialize() async {}

  @override
  Future<void> activate() async {}

  @override
  Future<void> deactivate() async {}

  @override
  Future<void> dispose() async {
    await _contentChanges.close();
    await _saveStateChanges.close();
    await _focusChanges.close();
    await _errors.close();
  }

  @override
  bool canHandle(String filePath) {
    final extension = filePath.substring(filePath.lastIndexOf('.'));
    return supportedFileExtensions.contains(extension);
  }

  bool canHandleMimeType(String mimeType) {
    return supportedMimeTypes.contains(mimeType);
  }

  @override
  Future<TabModel> createTabForFile(String filePath) async {
    if (!canHandle(filePath)) {
      throw UnsupportedError('File type not supported: $filePath');
    }
    
    final fileName = filePath.split('/').last;
    return TabModel(
      id: 'tab-${DateTime.now().millisecondsSinceEpoch}',
      title: fileName,
      contentType: providerId,
      metadata: {'filePath': filePath},
    );
  }

  @override
  Widget buildContent(BuildContext context, TabModel tab) {
    return Container(
      key: ValueKey(tab.id),
      child: Text('Content for ${tab.title}'),
    );
  }

  @override
  Future<void> saveContent(TabModel tab) async {
    lastSavedPath = tab.metadata['filePath'];
    lastSavedContent = tab.metadata['content'];
    _saveStateChanges.add(false);
  }

  @override
  Future<void> reloadContent(TabModel tab) async {
    reloadCount++;
    tab.metadata['content'] = 'Reloaded content';
  }

  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    return Map<String, dynamic>.from(tab.metadata['state'] ?? {});
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    tab.metadata['state'] = state;
  }

  @override
  bool get supportsSearch => capabilities.searchable;

  @override
  Future<List<SearchResult>> search(TabModel tab, String query, SearchOptions options) async {
    if (!supportsSearch) {
      throw UnsupportedError('Search not supported');
    }

    final content = tab.metadata['content'] as String? ?? '';
    final lines = content.split('\n');
    final results = <SearchResult>[];

    for (int i = 0; i < lines.length; i++) {
      if (lines[i].contains(query)) {
        results.add(SearchResult(
          filePath: tab.metadata['filePath'] ?? '',
          line: i + 1,
          column: lines[i].indexOf(query) + 1,
          matchedText: query,
          lineContent: lines[i],
        ));
      }
    }

    return results;
  }

  @override
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options) async {
    if (!capabilities.editable || !capabilities.searchable) {
      throw UnsupportedError('Replace not supported');
    }

    final content = tab.metadata['content'] as String? ?? '';
    tab.metadata['content'] = content.replaceFirst(search, replace);
  }

  void notifyContentChanged(TabModel tab, dynamic content) {
    _contentChanges.add(ContentChangedEvent(tab: tab, content: content));
  }

  void markAsModified(TabModel tab) {
    _saveStateChanges.add(true);
  }

  void handleFocus(TabModel tab) {
    _focusChanges.add(FocusEvent(tab: tab, hasFocus: true));
  }

  void handleBlur(TabModel tab) {
    _focusChanges.add(FocusEvent(tab: tab, hasFocus: false));
  }

  void reportError(TabModel tab, String message, dynamic error) {
    _errors.add(ContentError(
      tab: tab,
      message: message,
      error: error,
    ));
  }
}

// Mock Content Controller
class MockContentController extends ContentController<String> {
  bool isInitialized = false;
  bool isActive = false;
  bool isDisposed = false;
  bool failOnInitialize = false;
  int saveCount = 0;
  int reloadCount = 0;
  final List<String> actionHistory = [];
  int historyIndex = -1;

  MockContentController(TabModel tab) : super(tab);

  @override
  String get content => _content;
  String _content = '';

  @override
  ContentState get state => _state;
  ContentState _state = const ContentState(status: ContentStatus.loading);

  @override
  bool get hasUnsavedChanges => _state.hasUnsavedChanges;

  @override
  bool get canSave => hasUnsavedChanges && state.status != ContentStatus.error;

  @override
  bool get canUndo => historyIndex >= 0;

  @override
  bool get canRedo => historyIndex < actionHistory.length - 1;

  @override
  Future<void> initialize() async {
    if (failOnInitialize) {
      setError('Initialization failed');
      throw Exception('Mock initialization failure');
    }
    await Future.delayed(const Duration(milliseconds: 10));
    isInitialized = true;
    setStatus(ContentStatus.ready);
  }

  @override
  Future<void> activate() async {
    isActive = true;
  }

  @override
  Future<void> deactivate() async {
    isActive = false;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
    isActive = false;
    // Streams are handled by the base class
  }

  @override
  Future<void> save() async {
    await Future.delayed(const Duration(milliseconds: 10));
    saveCount++;
    _state = ContentState(
      status: ContentStatus.ready,
      hasUnsavedChanges: false,
      metadata: _state.metadata,
    );
    notifyStateChange(_state);
  }

  @override
  Future<void> reload() async {
    await Future.delayed(const Duration(milliseconds: 10));
    reloadCount++;
    _state = ContentState(
      status: ContentStatus.ready,
      hasUnsavedChanges: false,
      metadata: _state.metadata,
    );
    notifyStateChange(_state);
  }

  @override
  Future<void> undo() async {
    if (canUndo) {
      historyIndex--;
    }
  }

  @override
  Future<void> redo() async {
    if (canRedo) {
      historyIndex++;
    }
  }

  void markAsModified() {
    _state = ContentState(
      status: _state.status,
      hasUnsavedChanges: true,
      metadata: _state.metadata,
    );
    notifyStateChange(_state);
  }

  void performAction(String action) {
    // Clear redo stack
    if (historyIndex < actionHistory.length - 1) {
      actionHistory.removeRange(historyIndex + 1, actionHistory.length);
    }
    
    actionHistory.add(action);
    historyIndex = actionHistory.length - 1;
    
    // Limit history size
    if (actionHistory.length > 100) {
      actionHistory.removeAt(0);
      historyIndex--;
    }
  }

  void updateContent(String newContent) {
    _content = newContent;
    notifyContentChange(newContent);
  }

  void setError(String errorMessage) {
    _state = ContentState(
      status: ContentStatus.error,
      hasUnsavedChanges: _state.hasUnsavedChanges,
      errorMessage: errorMessage,
      metadata: _state.metadata,
    );
    notifyStateChange(_state);
  }

  void setStatus(ContentStatus status) {
    _state = ContentState(
      status: status,
      hasUnsavedChanges: _state.hasUnsavedChanges,
      errorMessage: _state.errorMessage,
      metadata: _state.metadata,
    );
    notifyStateChange(_state);
  }

  void updateMetadata(Map<String, dynamic> metadata) {
    _state = ContentState(
      status: _state.status,
      hasUnsavedChanges: _state.hasUnsavedChanges,
      errorMessage: _state.errorMessage,
      metadata: {..._state.metadata, ...metadata},
    );
    notifyStateChange(_state);
  }
}

// Mock Stateful Content Provider
class MockStatefulContentProvider extends StatefulContentProvider<String, MockContentController> {
  @override
  final String providerId;
  
  @override
  final String displayName;
  
  @override
  final IconData icon;

  bool failOnInitialize = false;

  MockStatefulContentProvider({
    required this.providerId,
    required this.displayName,
    required this.icon,
  });

  @override
  String get id => providerId;

  @override
  String get name => displayName;

  @override
  String get version => '1.0.0';

  @override
  List<String> get dependencies => [];

  @override
  PluginMetadata get metadata => PluginMetadata(
    author: 'Test',
    description: 'Mock stateful content provider for testing',
  );

  @override
  List<String> get supportedFileExtensions => ['.txt'];

  @override
  List<String> get supportedMimeTypes => ['text/plain'];

  @override
  ContentCapabilities get capabilities => const ContentCapabilities(
    editable: true,
    searchable: true,
    saveable: true,
    reloadable: true,
  );

  @override
  MockContentController createController(TabModel tab) {
    final controller = MockContentController(tab);
    controller.failOnInitialize = failOnInitialize;
    return controller;
  }

  MockContentController getOrCreateController(TabModel tab) {
    return controllers.putIfAbsent(tab.id, () => createController(tab));
  }

  int get controllerCount => controllers.length;

  @override
  Widget buildContentWithController(
    BuildContext context,
    TabModel tab,
    MockContentController controller,
  ) {
    return Container(
      key: ValueKey(tab.id),
      child: Text('Stateful content for ${tab.title}'),
    );
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> activate() async {}

  @override
  Future<void> deactivate() async {}

  @override
  Future<void> dispose() async {
    for (final controller in controllers.values) {
      await controller.dispose();
    }
    controllers.clear();
  }

  @override
  bool canHandle(String filePath) {
    final extension = filePath.substring(filePath.lastIndexOf('.'));
    return supportedFileExtensions.contains(extension);
  }

  @override
  Future<TabModel> createTabForFile(String filePath) async {
    final fileName = filePath.split('/').last;
    return TabModel(
      id: 'tab-${DateTime.now().millisecondsSinceEpoch}',
      title: fileName,
      contentType: providerId,
      metadata: {'filePath': filePath},
    );
  }

  @override
  Future<Map<String, dynamic>> serializeState(TabModel tab) async {
    final controller = getController(tab.id);
    if (controller != null) {
      return {
        'content': controller.content,
        'metadata': controller.state.metadata,
        'hasUnsavedChanges': controller.hasUnsavedChanges,
      };
    }
    return {};
  }

  @override
  Future<void> restoreState(TabModel tab, Map<String, dynamic> state) async {
    final controller = getOrCreateController(tab);
    await controller.initialize();
    
    if (state['content'] != null) {
      controller.updateContent(state['content']);
    }
    if (state['metadata'] != null) {
      controller.updateMetadata(state['metadata']);
    }
    if (state['hasUnsavedChanges'] == true) {
      controller.markAsModified();
    }
  }

  @override
  bool get supportsSearch => true;

  @override
  Future<List<SearchResult>> search(TabModel tab, String query, SearchOptions options) async {
    final controller = getController(tab.id);
    if (controller == null) return [];

    final lines = controller.content.split('\n');
    final results = <SearchResult>[];

    for (int i = 0; i < lines.length; i++) {
      if (lines[i].contains(query)) {
        results.add(SearchResult(
          filePath: tab.metadata['filePath'] ?? '',
          line: i + 1,
          column: lines[i].indexOf(query) + 1,
          matchedText: query,
          lineContent: lines[i],
        ));
      }
    }

    return results;
  }

  @override
  Future<void> replace(TabModel tab, String search, String replace, ReplaceOptions options) async {
    final controller = getController(tab.id);
    if (controller != null) {
      final newContent = controller.content.replaceFirst(search, replace);
      controller.updateContent(newContent);
      controller.markAsModified();
    }
  }
}

// Event classes for testing
class ContentChangedEvent {
  final TabModel tab;
  final dynamic content;

  ContentChangedEvent({required this.tab, required this.content});
}

class FocusEvent {
  final TabModel tab;
  final bool hasFocus;

  FocusEvent({required this.tab, required this.hasFocus});
}

class ContentError {
  final TabModel tab;
  final String message;
  final dynamic error;

  ContentError({
    required this.tab,
    required this.message,
    this.error,
  });
}

// Additional mock services for welcome provider testing

/// Mock service locator for testing
class MockServiceLocator {
  final Map<Type, dynamic> _services = {};
  bool shouldThrow = false;

  void registerSingleton<T>(T service) {
    _services[T] = service;
  }

  T get<T>() {
    if (shouldThrow) {
      throw Exception('Mock service locator failure');
    }

    if (_services.containsKey(T)) {
      return _services[T] as T;
    }

    throw Exception('Service not registered: $T');
  }

  void reset() {
    _services.clear();
  }
}

/// Mock plugin manager for testing
class MockPluginManager {
  final List<dynamic> _plugins = [];
  bool isInitialized = false;
  bool isDisposed = false;

  Future<void> initialize() async {
    isInitialized = true;
  }

  Future<void> dispose() async {
    isDisposed = true;
    _plugins.clear();
  }

  Future<void> registerPlugin(dynamic plugin) async {
    _plugins.add(plugin);
  }

  List<T> getPlugins<T>() {
    return _plugins.whereType<T>().toList();
  }

  dynamic getProviderForContentType(String contentType) {
    return null; // Mock implementation
  }

  dynamic getProviderForFile(String filePath) {
    return null; // Mock implementation
  }
}