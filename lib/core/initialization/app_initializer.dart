import '../services/service_locator.dart';
import '../events/event_bus.dart';
import '../plugins/plugin_manager.dart';
import '../commands/command_registry.dart';
import '../commands/command_executor.dart';
import '../commands/undo_redo_manager.dart';
import '../keyboard/keyboard_manager.dart';
import '../state/app_state_manager.dart';
import '../../providers/welcome_content_provider.dart';
import '../../providers/html_content_provider.dart';
import '../../providers/terminal_content_provider.dart';

/// Initializes the core architecture services and plugins
class AppInitializer {
  static bool _initialized = false;
  
  /// Initialize all core services and register plugins
  static Future<void> initialize() async {
    if (_initialized) return;
    
    final serviceLocator = ServiceLocator.instance;
    
    // 1. Create core services
    final eventBus = EventBus();
    final pluginManager = PluginManager(serviceLocator);
    final commandRegistry = CommandRegistry(eventBus);
    final undoRedoManager = UndoRedoManager();
    final commandExecutor = CommandExecutor(
      commandRegistry,
      eventBus,
      undoRedoManager,
    );
    final keyboardManager = KeyboardManager();
    final appStateManager = AppStateManager(eventBus);
    
    // 2. Register services in the service locator
    serviceLocator.registerSingleton<EventBus>(eventBus);
    serviceLocator.registerSingleton<PluginManager>(pluginManager);
    serviceLocator.registerSingleton<CommandRegistry>(commandRegistry);
    serviceLocator.registerSingleton<CommandExecutor>(commandExecutor);
    serviceLocator.registerSingleton<UndoRedoManager>(undoRedoManager);
    serviceLocator.registerSingleton<KeyboardManager>(keyboardManager);
    serviceLocator.registerSingleton<AppStateManager>(appStateManager);
    
    // 3. Initialize plugin manager
    await pluginManager.initialize();
    
    // 4. Register content provider plugins
    final welcomeProvider = WelcomeContentProvider();
    final htmlProvider = HtmlContentProvider();
    final terminalProvider = TerminalContentProvider();
    
    pluginManager.registerPlugin(welcomeProvider);
    pluginManager.registerPlugin(htmlProvider);
    pluginManager.registerPlugin(terminalProvider);
    
    // 5. Load all plugins
    await pluginManager.loadAllPlugins();
    
    _initialized = true;
  }
  
  /// Clean up all services
  static Future<void> dispose() async {
    if (!_initialized) return;
    
    final serviceLocator = ServiceLocator.instance;
    
    // Dispose services in reverse order
    final pluginManager = serviceLocator.get<PluginManager>();
    final keyboardManager = serviceLocator.get<KeyboardManager>();
    final appStateManager = serviceLocator.get<AppStateManager>();
    
    await pluginManager.dispose();
    keyboardManager.dispose();
    appStateManager.dispose();
    
    serviceLocator.reset();
    _initialized = false;
  }
  
  /// Check if the app is initialized
  static bool get isInitialized => _initialized;
}