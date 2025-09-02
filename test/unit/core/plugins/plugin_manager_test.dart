import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/plugins/plugin_manager.dart';
import 'package:viloterm/core/plugins/plugin.dart';
import 'package:viloterm/core/plugins/extension_registry.dart';
import 'package:viloterm/core/services/service_locator.dart';
import '../../../helpers/mocks/mock_plugins.dart';

void main() {
  group('PluginManager Registration', () {
    late PluginManager pluginManager;
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
    });

    tearDown(() {
      pluginManager.dispose();
      serviceLocator.dispose();
    });

    test('should register plugin and make it discoverable', () {
      // Arrange
      final plugin = MockPlugin(id: 'test-plugin', name: 'Test Plugin');
      
      // Act
      pluginManager.registerPlugin(plugin);
      
      // Assert
      expect(pluginManager.getPlugin('test-plugin'), equals(plugin));
      expect(pluginManager.isPluginLoaded('test-plugin'), isFalse); // Not loaded yet, just registered
    });

    test('should prevent duplicate plugin registration', () {
      // Arrange
      final plugin1 = MockPlugin(id: 'duplicate-plugin', name: 'Plugin 1');
      final plugin2 = MockPlugin(id: 'duplicate-plugin', name: 'Plugin 2');
      
      // Act
      pluginManager.registerPlugin(plugin1);
      
      // Assert
      expect(
        () => pluginManager.registerPlugin(plugin2),
        throwsA(
          predicate((e) =>
              e.toString().contains('duplicate-plugin') &&
              e.toString().contains('already registered')),
        ),
      );
    });

    test('should get plugins by type', () {
      // Arrange
      final contentProvider = MockContentProvider(
        id: 'cp1',
        providerId: 'test-provider',
        displayName: 'Test Provider',
      );
      final regularPlugin = MockPlugin(id: 'rp1', name: 'Regular Plugin');
      
      // Act
      pluginManager.registerPlugin(contentProvider);
      pluginManager.registerPlugin(regularPlugin);
      
      // Assert
      final contentProviders = pluginManager.getPluginsOfType<ContentProvider>();
      expect(contentProviders, hasLength(1));
      expect(contentProviders.first.id, equals('cp1'));
    });

    test('should list all registered plugins', () {
      // Arrange
      final plugin1 = MockPlugin(id: 'plugin1', name: 'Plugin 1');
      final plugin2 = MockPlugin(id: 'plugin2', name: 'Plugin 2');
      final plugin3 = MockPlugin(id: 'plugin3', name: 'Plugin 3');
      
      // Act
      pluginManager.registerPlugin(plugin1);
      pluginManager.registerPlugin(plugin2);
      pluginManager.registerPlugin(plugin3);
      
      // Assert
      final allPlugins = pluginManager.getAllPlugins();
      expect(allPlugins, hasLength(3));
      expect(allPlugins.map((p) => p.id), 
             containsAll(['plugin1', 'plugin2', 'plugin3']));
    });
  });

  group('PluginManager Lifecycle', () {
    late PluginManager pluginManager;
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
    });

    tearDown(() {
      pluginManager.dispose();
      serviceLocator.dispose();
    });

    test('should initialize plugin in correct order', () async {
      // Arrange
      final plugin = MockPlugin(id: 'lifecycle-test', name: 'Lifecycle Test');
      pluginManager.registerPlugin(plugin);
      
      // Act
      await pluginManager.loadPlugin('lifecycle-test');
      
      // Assert
      expect(plugin.isInitialized, isTrue);
      expect(plugin.isActivated, isTrue);
    });

    test('should initialize plugins with dependencies in correct order', () async {
      // Arrange
      final dependency = MockPlugin(id: 'dependency', name: 'Dependency');
      final dependent = MockDependentPlugin(
        id: 'dependent',
        dependencies: ['dependency'],
      );
      
      // Act
      pluginManager.registerPlugin(dependent);
      pluginManager.registerPlugin(dependency);
      
      await pluginManager.loadAllPlugins();
      
      // Assert
      expect(dependency.isInitialized, isTrue);
      expect(dependent.isInitialized, isTrue);
      // Verify dependency was initialized first
      expect(dependency.initializeTime!.isBefore(dependent.initializeTime!), isTrue);
    });

    test('should handle plugin disposal correctly', () async {
      // Arrange
      final plugin = MockPlugin(id: 'disposal-test', name: 'Disposal Test');
      pluginManager.registerPlugin(plugin);
      await pluginManager.loadPlugin('disposal-test');
      
      // Act
      await pluginManager.unloadPlugin('disposal-test');
      
      // Assert
      expect(plugin.isDisposed, isTrue);
      expect(plugin.isActivated, isFalse);
    });

    test('should dispose plugins in reverse dependency order', () async {
      // Arrange
      final dependency = MockPlugin(id: 'dep', name: 'Dependency');
      final dependent = MockDependentPlugin(
        id: 'dependent',
        dependencies: ['dep'],
      );
      
      pluginManager.registerPlugin(dependency);
      pluginManager.registerPlugin(dependent);
      await pluginManager.loadAllPlugins();
      
      // Act
      await pluginManager.dispose();
      
      // Assert
      expect(dependency.isDisposed, isTrue);
      expect(dependent.isDisposed, isTrue);
      // Verify dependent was disposed first
      expect(dependent.disposeTime!.isBefore(dependency.disposeTime!), isTrue);
    });

    test('should handle plugin activation and deactivation', () async {
      // Arrange
      final plugin = MockPlugin(id: 'activate-test', name: 'Activate Test');
      pluginManager.registerPlugin(plugin);
      
      // Act - Load (initialize and activate)
      await pluginManager.loadPlugin('activate-test');
      expect(plugin.isActivated, isTrue);
      
      // Act - Deactivate
      await pluginManager.deactivatePlugin('activate-test');
      expect(plugin.isActivated, isFalse);
      expect(plugin.isInitialized, isTrue); // Still initialized
      
      // Act - Reactivate
      await pluginManager.activatePlugin('activate-test');
      expect(plugin.isActivated, isTrue);
    });
  });

  group('PluginManager Dependency Resolution', () {
    late PluginManager pluginManager;
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
    });

    test('should detect missing dependencies', () {
      // Arrange
      final dependent = MockDependentPlugin(
        id: 'dependent',
        dependencies: ['missing-dependency'],
      );
      
      // Act
      pluginManager.registerPlugin(dependent);
      
      // Assert
      expect(
        () => pluginManager.loadPlugin('dependent'),
        throwsA(
          predicate((e) =>
              e.toString().contains('missing-dependency') &&
              e.toString().contains('not found')),
        ),
      );
    });

    test('should detect circular dependencies', () {
      // Arrange
      final pluginA = MockDependentPlugin(
        id: 'plugin-a',
        dependencies: ['plugin-b'],
      );
      final pluginB = MockDependentPlugin(
        id: 'plugin-b',
        dependencies: ['plugin-a'],
      );
      
      // Act
      pluginManager.registerPlugin(pluginA);
      pluginManager.registerPlugin(pluginB);
      
      // Assert
      expect(
        () => pluginManager.loadAllPlugins(),
        throwsA(
          predicate((e) =>
              e.toString().contains('Circular dependency')),
        ),
      );
    });

    test('should resolve complex dependency chains', () async {
      // Arrange
      final pluginA = MockPlugin(id: 'a', name: 'A');
      final pluginB = MockDependentPlugin(id: 'b', dependencies: ['a']);
      final pluginC = MockDependentPlugin(id: 'c', dependencies: ['a', 'b']);
      final pluginD = MockDependentPlugin(id: 'd', dependencies: ['c']);
      
      // Act
      pluginManager.registerPlugin(pluginD);
      pluginManager.registerPlugin(pluginB);
      pluginManager.registerPlugin(pluginC);
      pluginManager.registerPlugin(pluginA);
      
      await pluginManager.loadAllPlugins();
      
      // Assert - All should be loaded
      expect(pluginA.isInitialized, isTrue);
      expect(pluginB.isInitialized, isTrue);
      expect(pluginC.isInitialized, isTrue);
      expect(pluginD.isInitialized, isTrue);
      
      // Verify load order
      expect(pluginA.initializeTime!.isBefore(pluginB.initializeTime!), isTrue);
      expect(pluginB.initializeTime!.isBefore(pluginC.initializeTime!), isTrue);
      expect(pluginC.initializeTime!.isBefore(pluginD.initializeTime!), isTrue);
    });
  });

  group('Plugin Error Handling', () {
    late PluginManager pluginManager;
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
    });

    test('should isolate plugin initialization errors', () async {
      // Arrange
      final failingPlugin = MockFailingPlugin(
        id: 'failing-plugin',
        failOnInitialize: true,
      );
      final workingPlugin = MockPlugin(id: 'working-plugin', name: 'Working');
      
      pluginManager.registerPlugin(failingPlugin);
      pluginManager.registerPlugin(workingPlugin);
      
      // Act
      await pluginManager.loadAllPlugins();
      
      // Assert
      expect(failingPlugin.isInitialized, isFalse);
      expect(workingPlugin.isInitialized, isTrue);
      expect(pluginManager.getPluginStatus('failing-plugin'), 
             equals(PluginStatus.failed));
      expect(pluginManager.getPluginStatus('working-plugin'), 
             equals(PluginStatus.active));
    });

    test('should provide clear error information for plugin failures', () async {
      // Arrange
      final failingPlugin = MockFailingPlugin(
        id: 'error-info-test',
        failOnActivate: true,
      );
      pluginManager.registerPlugin(failingPlugin);
      
      // Act
      await pluginManager.loadPlugin('error-info-test');
      
      // Assert
      final status = pluginManager.getPluginStatus('error-info-test');
      expect(status, equals(PluginStatus.failed));
      
      final error = pluginManager.getPluginError('error-info-test');
      expect(error, isNotNull);
      expect(error!.message, contains('Mock activation failure'));
    });

    test('should handle plugin disposal errors gracefully', () async {
      // Arrange
      final failingPlugin = MockFailingPlugin(
        id: 'dispose-fail',
        failOnDispose: true,
      );
      pluginManager.registerPlugin(failingPlugin);
      await pluginManager.loadPlugin('dispose-fail');
      
      // Act & Assert - Should not throw
      await expectLater(
        pluginManager.unloadPlugin('dispose-fail'),
        completes,
      );
      
      // Verify error was captured
      final error = pluginManager.getPluginError('dispose-fail');
      expect(error, isNotNull);
      expect(error!.message, contains('Mock disposal failure'));
    });
  });

  group('ExtensionRegistry', () {
    late ExtensionRegistry extensionRegistry;

    setUp(() {
      extensionRegistry = ExtensionRegistry();
    });

    test('should register and query extension contributions', () {
      // Arrange
      final command = TestCommand(id: 'test-command', title: 'Test Command');
      
      // Act
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'test-command',
          contribution: command,
        ),
      );
      
      // Assert
      final commands = extensionRegistry.getExtensions<Command>(ExtensionPoint.command);
      expect(commands, hasLength(1));
      expect(commands.first.id, equals('test-command'));
      expect(commands.first.contribution, equals(command));
    });

    test('should unregister extension contributions', () {
      // Arrange
      final command = TestCommand(id: 'removable', title: 'Removable');
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'removable-command',
          contribution: command,
        ),
      );
      
      // Act
      extensionRegistry.unregisterExtension('removable-command');
      
      // Assert
      final commands = extensionRegistry.getExtensions<Command>(ExtensionPoint.command);
      expect(commands, isEmpty);
    });

    test('should handle multiple contributions to same extension point', () {
      // Arrange
      final command1 = TestCommand(id: 'cmd1', title: 'Command 1');
      final command2 = TestCommand(id: 'cmd2', title: 'Command 2');
      final command3 = TestCommand(id: 'cmd3', title: 'Command 3');
      
      // Act
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'cmd1',
          contribution: command1,
        ),
      );
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'cmd2',
          contribution: command2,
        ),
      );
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'cmd3',
          contribution: command3,
        ),
      );
      
      // Assert
      final commands = extensionRegistry.getExtensions<Command>(ExtensionPoint.command);
      expect(commands, hasLength(3));
      expect(commands.map((e) => e.id), containsAll(['cmd1', 'cmd2', 'cmd3']));
    });

    test('should separate contributions by extension point', () {
      // Arrange
      final command = TestCommand(id: 'test-cmd', title: 'Test');
      final menuItem = TestMenuItem(id: 'test-menu', label: 'Test Menu');
      
      // Act
      extensionRegistry.registerExtension(
        ExtensionContribution<Command>(
          point: ExtensionPoint.command,
          id: 'test-cmd',
          contribution: command,
        ),
      );
      extensionRegistry.registerExtension(
        ExtensionContribution<MenuItem>(
          point: ExtensionPoint.menu,
          id: 'test-menu',
          contribution: menuItem,
        ),
      );
      
      // Assert
      final commands = extensionRegistry.getExtensions<Command>(ExtensionPoint.command);
      final menus = extensionRegistry.getExtensions<MenuItem>(ExtensionPoint.menu);
      
      expect(commands, hasLength(1));
      expect(menus, hasLength(1));
      expect(commands.first.contribution, isA<Command>());
      expect(menus.first.contribution, isA<MenuItem>());
    });
  });

  group('PluginManager Performance', () {
    late PluginManager pluginManager;
    late ServiceLocator serviceLocator;

    setUp(() {
      serviceLocator = ServiceLocator();
      pluginManager = PluginManager(serviceLocator);
    });

    test('should load many plugins efficiently', () async {
      // Arrange - Create 50 plugins
      final plugins = <Plugin>[];
      for (int i = 0; i < 50; i++) {
        plugins.add(MockPlugin(id: 'plugin-$i', name: 'Plugin $i'));
      }
      
      // Act
      final stopwatch = Stopwatch()..start();
      
      for (final plugin in plugins) {
        pluginManager.registerPlugin(plugin);
      }
      
      await pluginManager.loadAllPlugins();
      stopwatch.stop();
      
      // Assert - Should load in reasonable time
      expect(stopwatch.elapsedMilliseconds, lessThan(5000)); // 5 seconds for 50 plugins
      
      // Verify all loaded
      for (final plugin in plugins) {
        expect(pluginManager.isPluginLoaded(plugin.id), isTrue);
      }
    });

    test('should query plugins quickly', () {
      // Arrange - Register many plugins
      for (int i = 0; i < 100; i++) {
        pluginManager.registerPlugin(
          MockPlugin(id: 'plugin-$i', name: 'Plugin $i'),
        );
      }
      
      // Act & Assert - Query should be fast
      final stopwatch = Stopwatch()..start();
      
      for (int i = 0; i < 1000; i++) {
        pluginManager.getPlugin('plugin-${i % 100}');
      }
      
      stopwatch.stop();
      
      // Should be less than 1ms per query
      expect(stopwatch.elapsedMilliseconds / 1000, lessThan(1));
    });
  });
}