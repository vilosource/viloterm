import 'package:flutter/material.dart';
import 'service_locator.dart';
import '../plugins/plugin_manager.dart';
import '../events/event_bus.dart';
import '../events/event.dart';
import '../commands/command_registry.dart';
import '../commands/command_executor.dart';
import '../commands/command.dart';
import '../commands/command_result.dart';
import '../commands/undo_redo_manager.dart';
import '../../providers/welcome_content_provider.dart';
import '../../providers/html_content_provider.dart';
import '../../providers/terminal_content_provider.dart';

/// Initializes the application architecture
class AppInitializer {
  static AppInitializer? _instance;
  
  final ServiceLocator _serviceLocator = ServiceLocator();
  late final PluginManager _pluginManager;
  late final EventBus _eventBus;
  late final CommandRegistry _commandRegistry;
  late final CommandExecutor _commandExecutor;
  late final UndoRedoManager _undoRedoManager;
  
  // Content providers
  late final WelcomeContentProvider _welcomeProvider;
  late final HtmlContentProvider _htmlProvider;
  late final TerminalContentProvider _terminalProvider;
  
  bool _isInitialized = false;
  
  AppInitializer._();
  
  /// Gets the singleton instance
  static AppInitializer get instance {
    _instance ??= AppInitializer._();
    return _instance!;
  }
  
  /// Gets the service locator
  ServiceLocator get serviceLocator => _serviceLocator;
  
  /// Gets the plugin manager
  PluginManager get pluginManager => _pluginManager;
  
  /// Gets the event bus
  EventBus get eventBus => _eventBus;
  
  /// Gets the command registry
  CommandRegistry get commandRegistry => _commandRegistry;
  
  /// Gets the command executor
  CommandExecutor get commandExecutor => _commandExecutor;
  
  /// Checks if the app is initialized
  bool get isInitialized => _isInitialized;
  
  /// Initializes the application architecture
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Initialize core services
      await _initializeCoreServices();
      
      // Initialize plugin system
      await _initializePluginSystem();
      
      // Initialize command system
      await _initializeCommandSystem();
      
      // Register content providers
      await _registerContentProviders();
      
      // Load all plugins
      await _pluginManager.loadAllPlugins();
      
      _isInitialized = true;
      
      // Emit initialization complete event
      _eventBus.emit(AppInitializedEvent());
      
    } catch (e) {
      debugPrint('Failed to initialize app: $e');
      rethrow;
    }
  }
  
  /// Initializes core services
  Future<void> _initializeCoreServices() async {
    // Create and register event bus
    _eventBus = EventBus();
    _serviceLocator.registerSingleton<EventBus>(_eventBus);
    
    // Create and register plugin manager
    _pluginManager = PluginManager(_serviceLocator);
    _serviceLocator.registerSingleton<PluginManager>(_pluginManager);
  }
  
  /// Initializes the plugin system
  Future<void> _initializePluginSystem() async {
    await _pluginManager.initialize();
  }
  
  /// Initializes the command system
  Future<void> _initializeCommandSystem() async {
    // Create command registry
    _commandRegistry = CommandRegistry(_eventBus);
    _serviceLocator.registerSingleton<CommandRegistry>(_commandRegistry);
    
    // Create undo/redo manager
    _undoRedoManager = UndoRedoManager();
    _serviceLocator.registerSingleton<UndoRedoManager>(_undoRedoManager);
    
    // Create command executor
    _commandExecutor = CommandExecutor(_commandRegistry, _eventBus, _undoRedoManager);
    _serviceLocator.registerSingleton<CommandExecutor>(_commandExecutor);
    
    // Register default commands
    _registerDefaultCommands();
  }
  
  /// Registers content providers as plugins
  Future<void> _registerContentProviders() async {
    // Create content providers
    _welcomeProvider = WelcomeContentProvider();
    _htmlProvider = HtmlContentProvider();
    _terminalProvider = TerminalContentProvider();
    
    // Register with plugin manager
    _pluginManager.registerPlugin(_welcomeProvider);
    _pluginManager.registerPlugin(_htmlProvider);
    _pluginManager.registerPlugin(_terminalProvider);
    
    // Register with service locator for direct access
    _serviceLocator.registerSingleton<WelcomeContentProvider>(_welcomeProvider);
    _serviceLocator.registerSingleton<HtmlContentProvider>(_htmlProvider);
    _serviceLocator.registerSingleton<TerminalContentProvider>(_terminalProvider);
  }
  
  /// Registers default application commands
  void _registerDefaultCommands() {
    // File commands
    _commandRegistry.registerCommand(_SimpleCommand(
      'file.new',
      'New File',
      'Create a new file',
      'File',
      ['ctrl+n'],
      () async {
        _eventBus.emit(NewFileRequestedEvent());
      },
    ));
    
    _commandRegistry.registerCommand(_SimpleCommand(
      'file.open',
      'Open File',
      'Open an existing file',
      'File',
      ['ctrl+o'],
      () async {
        _eventBus.emit(OpenFileRequestedEvent());
      },
    ));
    
    _commandRegistry.registerCommand(_SimpleCommand(
      'file.save',
      'Save File',
      'Save current file',
      'File',
      ['ctrl+s'],
      () async {
        _eventBus.emit(SaveFileRequestedEvent());
      },
    ));
    
    // Tab commands
    _commandRegistry.registerCommand(_SimpleCommand(
      'tab.new.terminal',
      'New Terminal',
      'Create a new terminal tab',
      'Tab',
      ['ctrl+shift+t'],
      () async {
        _eventBus.emit(NewTerminalTabRequestedEvent());
      },
    ));
    
    _commandRegistry.registerCommand(_SimpleCommand(
      'tab.new.html',
      'New HTML Viewer',
      'Create a new HTML viewer tab',
      'Tab',
      ['ctrl+shift+h'],
      () async {
        _eventBus.emit(NewHtmlTabRequestedEvent());
      },
    ));
    
    _commandRegistry.registerCommand(_SimpleCommand(
      'tab.close',
      'Close Tab',
      'Close the current tab',
      'Tab',
      ['ctrl+w'],
      () async {
        _eventBus.emit(CloseTabRequestedEvent());
      },
    ));
    
    // Edit commands
    _commandRegistry.registerCommand(_SimpleCommand(
      'edit.undo',
      'Undo',
      'Undo last action',
      'Edit',
      ['ctrl+z'],
      () async {
        await _undoRedoManager.undo();
      },
    ));
    
    _commandRegistry.registerCommand(_SimpleCommand(
      'edit.redo',
      'Redo',
      'Redo last undone action',
      'Edit',
      ['ctrl+y'],
      () async {
        await _undoRedoManager.redo();
      },
    ));
  }
  
  /// Disposes all resources
  Future<void> dispose() async {
    if (!_isInitialized) return;
    
    try {
      // Dispose plugins
      await _pluginManager.dispose();
      
      // Clear command registry
      _commandRegistry.clear();
      
      // Clear service locator
      _serviceLocator.reset();
      
      _isInitialized = false;
    } catch (e) {
      debugPrint('Error during app disposal: $e');
    }
  }
}

// Event definitions
class AppInitializedEvent extends Event {
  AppInitializedEvent() : super();
}

class NewFileRequestedEvent extends Event {
  NewFileRequestedEvent() : super();
}

class OpenFileRequestedEvent extends Event {
  OpenFileRequestedEvent() : super();
}

class SaveFileRequestedEvent extends Event {
  SaveFileRequestedEvent() : super();
}

class NewTerminalTabRequestedEvent extends Event {
  NewTerminalTabRequestedEvent() : super();
}

class NewHtmlTabRequestedEvent extends Event {
  NewHtmlTabRequestedEvent() : super();
}

class CloseTabRequestedEvent extends Event {
  final String? tabId;
  CloseTabRequestedEvent({this.tabId}) : super();
}

// Simple command implementation for basic commands
class _SimpleCommand extends Command {
  final String _id;
  final String _name;
  final String _description;
  final String _category;
  final List<String> _shortcuts;
  final Function() _handler;
  
  _SimpleCommand(
    this._id,
    this._name,
    this._description,
    this._category,
    this._shortcuts,
    this._handler,
  );

  @override
  String get id => _id;

  @override
  String get name => _name;

  @override
  String get description => _description;

  @override
  String get category => _category;

  @override
  List<String> get shortcuts => _shortcuts;

  @override
  bool get canUndo => false;

  @override
  bool get canExecute => true;

  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    // Simple commands don't need parameter validation
  }

  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    final stopwatch = Stopwatch()..start();
    try {
      await _handler();
      return CommandResult(
        success: true,
        executionTime: stopwatch.elapsed,
      );
    } catch (e) {
      return CommandResult(
        success: false,
        error: e.toString(),
        executionTime: stopwatch.elapsed,
      );
    }
  }

  @override
  Future<CommandResult> undo() async {
    return CommandResult(
      success: false,
      error: 'This command cannot be undone',
      executionTime: Duration.zero,
    );
  }
}