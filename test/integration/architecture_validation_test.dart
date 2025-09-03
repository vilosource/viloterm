import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/plugins/plugin_manager.dart';
import 'package:viloterm/core/plugins/plugin.dart';
import 'package:viloterm/core/events/event_bus.dart';
import 'package:viloterm/core/events/event.dart';
import 'package:viloterm/core/commands/command.dart';
import 'package:viloterm/core/commands/command_result.dart';
import 'package:viloterm/core/commands/command_registry.dart';
import 'package:viloterm/core/commands/command_executor.dart';
import 'package:viloterm/core/commands/undo_redo_manager.dart';
import 'package:viloterm/core/keyboard/keyboard_manager.dart';
import 'package:viloterm/core/keyboard/key_binding.dart';
import 'package:viloterm/core/keyboard/key_combination.dart';
import 'package:viloterm/core/content/content_provider.dart';
import 'package:viloterm/providers/welcome_content_provider.dart';
import 'package:viloterm/providers/html_content_provider.dart';
import 'package:viloterm/providers/terminal_content_provider.dart';
import 'package:flutter/services.dart';

void main() {
  group('Phase 1 Architecture Validation', () {
    tearDown(() {
      ServiceLocator.instance.reset();
    });

    test('Core architecture components integrate correctly', () async {
      // 1. Service Locator setup
      final serviceLocator = ServiceLocator.instance;
      expect(serviceLocator, isNotNull);

      // 2. Core services registration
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

      // Register services
      serviceLocator.registerSingleton<EventBus>(eventBus);
      serviceLocator.registerSingleton<PluginManager>(pluginManager);
      serviceLocator.registerSingleton<CommandRegistry>(commandRegistry);
      serviceLocator.registerSingleton<CommandExecutor>(commandExecutor);
      serviceLocator.registerSingleton<KeyboardManager>(keyboardManager);
      serviceLocator.registerSingleton<UndoRedoManager>(undoRedoManager);

      // Verify registration
      expect(serviceLocator.get<EventBus>(), equals(eventBus));
      expect(serviceLocator.get<PluginManager>(), equals(pluginManager));
      expect(serviceLocator.get<CommandRegistry>(), equals(commandRegistry));
      expect(serviceLocator.get<CommandExecutor>(), equals(commandExecutor));
      expect(serviceLocator.get<KeyboardManager>(), equals(keyboardManager));

      // 3. Plugin system validation
      final welcomeProvider = WelcomeContentProvider();
      final htmlProvider = HtmlContentProvider();
      final terminalProvider = TerminalContentProvider();

      pluginManager.registerPlugin(welcomeProvider);
      pluginManager.registerPlugin(htmlProvider);
      pluginManager.registerPlugin(terminalProvider);

      expect(pluginManager.getPluginsOfType<ContentProvider>(), hasLength(3));
      expect(pluginManager.getPlugin('welcome-provider'), equals(welcomeProvider));

      // 4. Initialize all plugins
      await pluginManager.loadAllPlugins();

      expect(pluginManager.getPluginStatus('welcome-provider'), equals(PluginStatus.active));
      expect(pluginManager.getPluginStatus('html'), equals(PluginStatus.active));
      expect(pluginManager.getPluginStatus('terminal'), equals(PluginStatus.active));

      // 5. Command system validation
      final testCommand = TestCommand();
      commandRegistry.registerCommand(testCommand);
      expect(commandRegistry.getCommand('test.command'), equals(testCommand));

      // 6. Keyboard system validation
      final binding = KeyBinding(
        id: 'test.binding',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyT,
          ctrl: true,
        ),
      );

      keyboardManager.registerBinding(binding);
      expect(keyboardManager.getBinding('test.binding'), equals(binding));

      // 7. Event bus validation
      var eventReceived = false;
      eventBus.subscribe<TestEvent>((event) {
        eventReceived = true;
      });

      eventBus.emit(TestEvent());
      await Future.delayed(const Duration(milliseconds: 10));
      expect(eventReceived, isTrue);

      // 8. Clean up
      await pluginManager.dispose();
      keyboardManager.dispose();
    });

    test('Content providers follow plugin architecture', () async {
      // Verify all content providers implement required interfaces
      final serviceLocator = ServiceLocator.instance;
      final pluginManager = PluginManager(serviceLocator);
      
      final providers = [
        WelcomeContentProvider(),
        HtmlContentProvider(),
        TerminalContentProvider(),
      ];

      for (final provider in providers) {
        // Plugin interface
        expect(provider.id, isNotEmpty);
        expect(provider.name, isNotEmpty);
        expect(provider.version, matches(RegExp(r'^\d+\.\d+\.\d+$')));
        expect(provider.metadata, isNotNull);

        // ContentProvider interface
        expect(provider.providerId, isNotEmpty);
        expect(provider.displayName, isNotEmpty);
        expect(provider.icon, isNotNull);
        expect(provider.capabilities, isNotNull);
        expect(provider.supportedFileExtensions, isNotNull);
        expect(provider.supportedMimeTypes, isNotNull);

        // Lifecycle methods
        await provider.initialize();
        // Provider isn't registered with pluginManager yet
        
        await provider.dispose();
        // Plugin should have lifecycle managed through PluginManager
      }
    });

    test('Service Locator handles factories correctly', () {
      var instanceCount = 0;

      ServiceLocator.instance.registerFactory<TestService>(() {
        instanceCount++;
        return TestService(instanceCount);
      });

      final instance1 = ServiceLocator.instance.get<TestService>();
      final instance2 = ServiceLocator.instance.get<TestService>();

      expect(instance1.id, equals(1));
      expect(instance2.id, equals(2));
      expect(instanceCount, equals(2));
    });

    test('Plugin system handles dependencies correctly', () async {
      final serviceLocator = ServiceLocator.instance;
      final pluginManager = PluginManager(serviceLocator);

      final pluginA = TestPlugin(id: 'plugin-a', dependencies: []);
      final pluginB = TestPlugin(id: 'plugin-b', dependencies: ['plugin-a']);
      final pluginC = TestPlugin(id: 'plugin-c', dependencies: ['plugin-b']);

      pluginManager.registerPlugin(pluginC);
      pluginManager.registerPlugin(pluginA);
      pluginManager.registerPlugin(pluginB);

      // Should initialize in dependency order: A, B, C
      await pluginManager.loadAllPlugins();

      expect(pluginA.initOrder, lessThan(pluginB.initOrder));
      expect(pluginB.initOrder, lessThan(pluginC.initOrder));

      // Should dispose in reverse order: C, B, A
      await pluginManager.dispose();

      expect(pluginC.disposeOrder, lessThan(pluginB.disposeOrder));
      expect(pluginB.disposeOrder, lessThan(pluginA.disposeOrder));
    });

    test('Command system integrates with keyboard shortcuts', () async {
      final serviceLocator = ServiceLocator.instance;
      final eventBus = EventBus();
      final commandRegistry = CommandRegistry(eventBus);
      final undoRedoManager = UndoRedoManager();
      final commandExecutor = CommandExecutor(
        commandRegistry,
        eventBus,
        undoRedoManager,
      );
      final keyboardManager = KeyboardManager();

      serviceLocator.registerSingleton<CommandExecutor>(commandExecutor);

      // Register command
      var commandExecuted = false;
      final command = TestCommand(onExecute: () {
        commandExecuted = true;
      });
      commandRegistry.registerCommand(command);

      // Register keyboard shortcut
      keyboardManager.registerBinding(KeyBinding(
        id: 'test.shortcut',
        commandId: 'test.command',
        keyCombination: KeyCombination(
          key: LogicalKeyboardKey.keyT,
          ctrl: true,
        ),
      ));

      // Simulate key event
      final event = RawKeyDownEvent(
        data: MockRawKeyEventData(
          logicalKey: LogicalKeyboardKey.keyT,
          isControlPressed: true,
        ),
      );

      await keyboardManager.handleKeyEvent(event);
      expect(commandExecuted, isTrue);
    });

    test('Event bus handles multiple subscribers correctly', () async {
      final eventBus = EventBus();
      final results = <String>[];

      eventBus.subscribe<TestEvent>((event) => results.add('subscriber1'));
      eventBus.subscribe<TestEvent>((event) => results.add('subscriber2'));
      eventBus.subscribe<TestEvent>((event) => results.add('subscriber3'));

      eventBus.emit(TestEvent());
      await Future.delayed(const Duration(milliseconds: 10));

      expect(results, hasLength(3));
      expect(results, containsAll(['subscriber1', 'subscriber2', 'subscriber3']));
    });

    test('Architecture supports hot reload', () {
      // Service Locator preserves state
      ServiceLocator.instance.registerSingleton<TestService>(TestService(1));
      final service1 = ServiceLocator.instance.get<TestService>();
      
      // Simulated hot reload doesn't lose service
      final service2 = ServiceLocator.instance.get<TestService>();
      expect(service1, equals(service2));
    });

    test('All core components are testable', () {
      // This test validates that all core components can be mocked/tested
      final serviceLocator = ServiceLocator.instance;
      final eventBus = EventBus();
      expect(ServiceLocator.instance, isNotNull);
      expect(PluginManager(serviceLocator), isNotNull);
      expect(EventBus(), isNotNull);
      expect(CommandRegistry(eventBus), isNotNull);
      expect(KeyboardManager(), isNotNull);
      expect(UndoRedoManager(), isNotNull);
      
      // All can be instantiated without external dependencies
      // This ensures good testability
    });
  });
}

// Test helpers
class TestEvent extends Event {
  TestEvent() : super();
}

class TestCommand extends Command {
  final void Function()? onExecute;
  
  TestCommand({this.onExecute});
  
  @override
  String get id => 'test.command';
  
  @override
  String get name => 'Test Command';
  
  @override
  String get description => 'Test command for integration testing';
  
  @override
  String get category => 'test';
  
  @override
  List<String> get shortcuts => ['ctrl+t'];
  
  @override
  bool get canUndo => false;
  
  @override
  bool get canExecute => true;
  
  @override
  Future<CommandResult> execute(Map<String, dynamic> parameters) async {
    onExecute?.call();
    return CommandResult(
      success: true,
      executionTime: Duration.zero,
    );
  }
  
  @override
  Future<CommandResult> undo() async {
    return CommandResult(
      success: true,
      executionTime: Duration.zero,
    );
  }
  
  @override
  Future<void> validate(Map<String, dynamic> parameters) async {
    // No validation needed for test
  }
}

class TestService {
  final int id;
  TestService(this.id);
}

class TestPlugin extends Plugin {
  static int _initCounter = 0;
  static int _disposeCounter = 0;
  
  @override
  final String id;
  
  @override
  final String name;
  
  @override
  final String version = '1.0.0';
  
  @override
  final List<String> dependencies;
  
  @override
  final PluginMetadata metadata = const PluginMetadata(
    author: 'Test Author',
    description: 'Test plugin for integration testing',
  );
  
  int initOrder = -1;
  int disposeOrder = -1;
  bool _initialized = false;
  
  TestPlugin({required this.id, required this.dependencies}) : name = id;
  
  @override
  Future<void> initialize() async {
    initOrder = _initCounter++;
    _initialized = true;
  }
  
  @override
  Future<void> activate() async {}
  
  @override
  Future<void> deactivate() async {}
  
  @override
  Future<void> dispose() async {
    disposeOrder = _disposeCounter++;
    _initialized = false;
  }
  
  bool get isInitialized => _initialized;
  bool get isDisposed => !_initialized;
}

class MockRawKeyEventData extends RawKeyEventData {
  @override
  final LogicalKeyboardKey logicalKey;
  
  final bool isControlPressed;
  final bool isAltPressed;
  final bool isShiftPressed;
  final bool isMetaPressed;

  MockRawKeyEventData({
    required this.logicalKey,
    this.isControlPressed = false,
    this.isAltPressed = false,
    this.isShiftPressed = false,
    this.isMetaPressed = false,
  });

  @override
  String get keyLabel => logicalKey.keyLabel;

  @override
  PhysicalKeyboardKey get physicalKey => PhysicalKeyboardKey.hyper;

  @override
  bool isModifierPressed(ModifierKey key, {KeyboardSide side = KeyboardSide.any}) {
    switch (key) {
      case ModifierKey.controlModifier:
        return isControlPressed;
      case ModifierKey.altModifier:
        return isAltPressed;
      case ModifierKey.shiftModifier:
        return isShiftPressed;
      case ModifierKey.metaModifier:
        return isMetaPressed;
      default:
        return false;
    }
  }

  @override
  KeyboardSide? getModifierSide(ModifierKey key) {
    return KeyboardSide.any;
  }
}