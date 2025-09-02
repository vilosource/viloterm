import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:viloterm/core/services/interfaces/tab_manager.dart';
import 'package:viloterm/core/services/interfaces/layout_service.dart';
import 'package:viloterm/core/services/interfaces/theme_service.dart';
import 'package:viloterm/core/services/interfaces/configuration_service.dart';
import 'package:viloterm/core/services/interfaces/lifecycle.dart';
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/models/layout_model.dart';
import '../../../../helpers/mocks/mock_services.dart';
import '../../../../helpers/mocks/mock_core_services.dart';

void main() {
  group('ITabManager Interface', () {
    late MockTabManager tabManager;
    
    setUp(() {
      tabManager = MockTabManager();
    });
    
    test('should create new tab with required properties', () async {
      // Arrange
      const title = 'Test Tab';
      const contentType = 'terminal';
      final metadata = {'path': '/test'};
      
      // Act
      final tab = await tabManager.createTab(
        title: title,
        contentType: contentType,
        metadata: metadata,
      );
      
      // Assert
      expect(tab.id, isNotEmpty);
      expect(tab.title, equals(title));
      expect(tab.contentType, equals(contentType));
      expect(tab.metadata, equals(metadata));
    });
    
    test('should emit events on tab changes', () async {
      // Arrange
      final events = <TabEvent>[];
      tabManager.tabEvents.listen(events.add);
      
      // Act
      final tab = await tabManager.createTab(
        title: 'Tab 1',
        contentType: 'welcome',
      );
      await tabManager.activateTab(tab.id);
      await tabManager.closeTab(tab.id);
      
      // Wait for events to propagate
      await Future.delayed(Duration(milliseconds: 10));
      
      // Assert
      expect(events, hasLength(3));
      expect(events[0].type, equals(TabEventType.created));
      expect(events[1].type, equals(TabEventType.activated));
      expect(events[2].type, equals(TabEventType.closed));
    });
    
    test('should manage active tab correctly', () async {
      // Arrange
      final tab1 = await tabManager.createTab(
        title: 'Tab 1',
        contentType: 'terminal',
      );
      final tab2 = await tabManager.createTab(
        title: 'Tab 2',
        contentType: 'terminal',
      );
      
      // Act & Assert
      expect(tabManager.activeTab?.id, equals(tab2.id)); // Last created is active
      
      await tabManager.activateTab(tab1.id);
      expect(tabManager.activeTab?.id, equals(tab1.id));
    });
    
    test('should check if tab can be closed', () async {
      // Arrange
      final tab = await tabManager.createTab(
        title: 'Modified Tab',
        contentType: 'terminal',
      );
      
      // Act & Assert
      expect(tabManager.canCloseTab(tab.id), isTrue);
      
      // Simulate unsaved changes
      tabManager.setTabModified(tab.id, true);
      expect(tabManager.canCloseTab(tab.id), isFalse);
    });
  });
  
  group('ILayoutService Interface', () {
    late MockLayoutService layoutService;
    
    setUp(() {
      layoutService = MockLayoutService();
    });
    
    test('should split pane in specified direction', () async {
      // Arrange
      const paneId = 'main';
      const direction = SplitDirection.horizontal;
      const ratio = 0.5;
      
      // Act
      await layoutService.splitPane(
        paneId: paneId,
        direction: direction,
        ratio: ratio,
      );
      
      // Assert
      final layout = layoutService.currentLayout;
      expect(layout.panes, hasLength(2));
      expect(layout.panes.last.direction, equals(direction));
      expect(layout.panes.last.ratio, equals(ratio));
    });
    
    test('should emit layout events on changes', () async {
      // Arrange
      final events = <LayoutEvent>[];
      layoutService.layoutEvents.listen(events.add);
      
      // Act
      await layoutService.splitPane(
        paneId: 'main',
        direction: SplitDirection.vertical,
      );
      await layoutService.closePane('pane-2');
      
      // Wait for events
      await Future.delayed(Duration(milliseconds: 10));
      
      // Assert
      expect(events, hasLength(2));
      expect(events[0].type, equals(LayoutEventType.paneSplit));
      expect(events[1].type, equals(LayoutEventType.paneClosed));
    });
    
    test('should save and load layouts', () async {
      // Arrange
      const layoutName = 'custom-layout';
      await layoutService.splitPane(
        paneId: 'main',
        direction: SplitDirection.horizontal,
      );
      
      // Act
      await layoutService.saveLayout(layoutName);
      await layoutService.loadLayout('default'); // Load different layout
      await layoutService.loadLayout(layoutName); // Load saved layout
      
      // Assert
      final savedLayouts = layoutService.getSavedLayouts();
      expect(savedLayouts, contains(layoutName));
      expect(layoutService.currentLayout.panes, hasLength(2));
    });
  });
  
  group('IThemeService Interface', () {
    late MockThemeService themeService;
    
    setUp(() {
      themeService = MockThemeService();
    });
    
    test('should change theme and emit changes', () async {
      // Arrange
      final themeChanges = <ThemeData>[];
      themeService.themeChanges.listen(themeChanges.add);
      
      // Act
      await themeService.setTheme('dark');
      await themeService.setTheme('light');
      
      // Wait for events
      await Future.delayed(Duration(milliseconds: 10));
      
      // Assert
      expect(themeChanges, hasLength(2));
      expect(themeService.currentTheme.brightness, equals(Brightness.light));
    });
    
    test('should register custom themes', () async {
      // Arrange
      final customTheme = ThemeData(
        primarySwatch: Colors.purple,
        brightness: Brightness.dark,
      );
      
      // Act
      await themeService.registerTheme('custom-purple', customTheme);
      await themeService.setTheme('custom-purple');
      
      // Assert
      expect(themeService.isThemeRegistered('custom-purple'), isTrue);
      expect(themeService.currentTheme.primaryColor, 
             equals(customTheme.primaryColor));
    });
    
    test('should handle theme mode changes', () async {
      // Act & Assert
      await themeService.setThemeMode(ThemeMode.dark);
      expect(themeService.themeMode, equals(ThemeMode.dark));
      
      await themeService.setThemeMode(ThemeMode.light);
      expect(themeService.themeMode, equals(ThemeMode.light));
      
      await themeService.setThemeMode(ThemeMode.system);
      expect(themeService.themeMode, equals(ThemeMode.system));
    });
  });
  
  group('IConfigurationService Interface', () {
    late MockConfigurationService configService;
    
    setUp(() {
      configService = MockConfigurationService();
    });
    
    test('should get and set configuration values', () async {
      // Act
      await configService.setValue('editor.fontSize', 14);
      await configService.setValue('editor.theme', 'monokai');
      await configService.setValue('terminal.shell', '/bin/bash');
      
      // Assert
      expect(configService.getValue<int>('editor.fontSize'), equals(14));
      expect(configService.getValue<String>('editor.theme'), equals('monokai'));
      expect(configService.getValue<String>('terminal.shell'), equals('/bin/bash'));
    });
    
    test('should return default values for missing keys', () {
      // Act & Assert
      expect(
        configService.getValue<int>('missing.key', defaultValue: 42),
        equals(42),
      );
      expect(
        configService.getValue<String>('another.missing', defaultValue: 'default'),
        equals('default'),
      );
    });
    
    test('should emit configuration change events', () async {
      // Arrange
      final events = <ConfigurationChangeEvent>[];
      configService.configurationChanges.listen(events.add);
      
      // Act
      await configService.setValue('test.value', 123);
      await configService.removeValue('test.value');
      
      // Wait for events
      await Future.delayed(Duration(milliseconds: 10));
      
      // Assert
      expect(events, hasLength(2));
      expect(events[0].key, equals('test.value'));
      expect(events[0].newValue, equals(123));
      expect(events[1].key, equals('test.value'));
      expect(events[1].newValue, isNull);
    });
    
    test('should handle configuration sections', () async {
      // Arrange
      final editorConfig = {
        'fontSize': 14,
        'theme': 'dark',
        'tabSize': 2,
      };
      
      // Act
      await configService.updateSection('editor', editorConfig);
      final section = configService.getSection('editor');
      
      // Assert
      expect(section['fontSize'], equals(14));
      expect(section['theme'], equals('dark'));
      expect(section['tabSize'], equals(2));
    });
    
    test('should save and load configuration', () async {
      // Arrange
      await configService.setValue('test.persist', 'value');
      
      // Act
      await configService.saveConfiguration();
      await configService.resetToDefaults();
      expect(configService.getValue<String>('test.persist'), isNull);
      
      await configService.loadConfiguration();
      
      // Assert
      expect(configService.getValue<String>('test.persist'), equals('value'));
    });
  });
  
  group('Service Lifecycle Interfaces', () {
    test('should implement Initializable interface', () async {
      // Arrange
      final service = MockInitializableService();
      
      // Assert initial state
      expect(service.isInitialized, isFalse);
      
      // Act
      await service.initialize();
      
      // Assert after initialization
      expect(service.isInitialized, isTrue);
    });
    
    test('should implement Disposable interface', () async {
      // Arrange
      final service = MockDisposableService();
      
      // Assert initial state
      expect(service.isDisposed, isFalse);
      
      // Act
      await service.dispose();
      
      // Assert after disposal
      expect(service.isDisposed, isTrue);
    });
    
    test('should implement Configurable interface', () async {
      // Arrange
      final service = MockConfigurableService<Map<String, dynamic>>({});
      final config = {'option1': 'value1', 'option2': 42};
      
      // Act
      await service.updateConfiguration(config);
      
      // Assert
      expect(service.configuration, equals(config));
      
      // Test reset
      await service.resetConfiguration();
      expect(service.configuration, isEmpty);
    });
    
    test('should implement ServiceBase with status reporting', () async {
      // Arrange
      final service = MockServiceBase();
      final statuses = <ServiceStatus>[];
      service.statusChanges.listen(statuses.add);
      
      // Assert initial status
      expect(service.status, equals(ServiceStatus.uninitialized));
      expect(service.serviceName, isNotEmpty);
      
      // Act - Initialize
      await service.initialize();
      expect(service.status, equals(ServiceStatus.ready));
      
      // Act - Dispose
      await service.dispose();
      expect(service.status, equals(ServiceStatus.disposed));
      
      // Verify status changes were emitted
      await Future.delayed(Duration(milliseconds: 10));
      expect(statuses, contains(ServiceStatus.initializing));
      expect(statuses, contains(ServiceStatus.ready));
      expect(statuses, contains(ServiceStatus.disposing));
      expect(statuses, contains(ServiceStatus.disposed));
    });
    
    test('should provide health status', () async {
      // Arrange
      final service = MockServiceBase();
      await service.initialize();
      
      // Act
      final health = service.getHealthStatus();
      
      // Assert
      expect(health['status'], equals('ready'));
      expect(health['uptime'], isA<Duration>());
      expect(health['memory'], isA<int>());
    });
    
    test('should support service restart', () async {
      // Arrange
      final service = MockServiceBase();
      await service.initialize();
      expect(service.status, equals(ServiceStatus.ready));
      
      // Act
      await service.restart();
      
      // Assert
      expect(service.status, equals(ServiceStatus.ready));
      expect(service.restartCount, equals(1));
    });
  });
}