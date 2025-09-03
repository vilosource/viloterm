import 'package:flutter_test/flutter_test.dart';
import 'package:viloterm/core/initialization/app_initializer.dart';
import 'package:viloterm/core/services/service_locator.dart';
import 'package:viloterm/core/state/app_state_manager.dart' 
    show AppStateManager, TabRequestEvent, CommandExecutedEvent, ErrorEvent;
import 'package:viloterm/core/events/event_bus.dart';
// Don't import Event to avoid conflicts with ErrorEvent
import 'package:viloterm/core/models/tab_model.dart';
import 'package:viloterm/core/commands/command_registry.dart';
import 'package:viloterm/core/commands/command_executor.dart';

void main() {
  group('State Management Integration', () {
    setUp(() async {
      await AppInitializer.initialize();
    });

    tearDown(() async {
      await AppInitializer.dispose();
    });

    test('AppStateManager is properly integrated with core services', () {
      final serviceLocator = ServiceLocator.instance;
      
      // Verify all services are registered
      expect(() => serviceLocator.get<AppStateManager>(), returnsNormally);
      expect(() => serviceLocator.get<EventBus>(), returnsNormally);
      expect(() => serviceLocator.get<CommandRegistry>(), returnsNormally);
      expect(() => serviceLocator.get<CommandExecutor>(), returnsNormally);
      
      // Get the AppStateManager
      final appState = serviceLocator.get<AppStateManager>();
      expect(appState, isNotNull);
    });

    test('AppStateManager responds to EventBus events', () async {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      final eventBus = serviceLocator.get<EventBus>();
      
      // Initial state
      expect(appState.tabs, isEmpty);
      
      // Emit a tab request event
      final newTab = TabModel(
        id: 'test-tab',
        title: 'Test Tab',
        contentType: 'test',
      );
      
      eventBus.emit(TabRequestEvent('add', newTab));
      
      // Allow time for event processing
      await Future.delayed(const Duration(milliseconds: 10));
      
      // Verify tab was added
      expect(appState.tabs, hasLength(1));
      expect(appState.activeTabId, equals('test-tab'));
    });

    test('AppStateManager notifies listeners on state changes', () {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      
      var notificationCount = 0;
      appState.addListener(() {
        notificationCount++;
      });
      
      // Add a tab
      appState.addTab(TabModel(
        id: 'tab1',
        title: 'Tab 1',
        contentType: 'test',
      ));
      
      expect(notificationCount, equals(1));
      
      // Toggle sidebar
      appState.toggleSidebar();
      expect(notificationCount, equals(2));
      
      // Change theme
      appState.toggleTheme();
      expect(notificationCount, equals(3));
    });

    test('AppStateManager maintains tab lifecycle correctly', () {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      
      // Add multiple tabs
      appState.addTab(TabModel(id: '1', title: 'Tab 1', contentType: 'test'));
      appState.addTab(TabModel(id: '2', title: 'Tab 2', contentType: 'test'));
      appState.addTab(TabModel(id: '3', title: 'Tab 3', contentType: 'test'));
      
      expect(appState.tabs, hasLength(3));
      expect(appState.activeTabId, equals('3')); // Last added is active
      
      // Switch active tab
      appState.setActiveTab('1');
      expect(appState.activeTabId, equals('1'));
      
      // Remove middle tab
      appState.removeTab('2');
      expect(appState.tabs, hasLength(2));
      expect(appState.activeTabId, equals('1')); // Active tab unchanged
      
      // Remove active tab
      appState.removeTab('1');
      expect(appState.tabs, hasLength(1));
      expect(appState.activeTabId, equals('3')); // Switches to remaining tab
      
      // Remove last tab
      appState.removeTab('3');
      expect(appState.tabs, isEmpty);
      expect(appState.activeTabId, isNull);
    });

    test('AppStateManager persists and restores state', () {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      
      // Set up state
      appState.addTab(TabModel(id: '1', title: 'Tab 1', contentType: 'test'));
      appState.toggleSidebar();
      appState.setFontSize(16.0);
      
      // Serialize state
      final json = appState.toJson();
      expect(json['tabs'], hasLength(1));
      expect(json['fontSize'], equals(16.0));
      
      // Create new instance and restore
      final newAppState = AppStateManager(serviceLocator.get<EventBus>());
      newAppState.fromJson(json);
      
      expect(newAppState.tabs, hasLength(1));
      expect(newAppState.fontSize, equals(16.0));
      expect(newAppState.showSidebar, equals(appState.showSidebar));
    });

    test('AppStateManager integrates with command execution', () async {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      final eventBus = serviceLocator.get<EventBus>();
      
      // Initial state
      expect(appState.showSidebar, isTrue);
      
      // Emit command executed event for toggle sidebar
      eventBus.emit(CommandExecutedEvent('view.toggleSidebar', null));
      
      await Future.delayed(const Duration(milliseconds: 10));
      
      // Verify sidebar was toggled
      expect(appState.showSidebar, isFalse);
      
      // Toggle again
      eventBus.emit(CommandExecutedEvent('view.toggleSidebar', null));
      
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(appState.showSidebar, isTrue);
    });

    test('AppStateManager handles UI state correctly', () {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      
      // Test sidebar width constraints
      appState.setSidebarWidth(100.0);
      expect(appState.sidebarWidth, equals(150.0)); // Clamped to min
      
      appState.setSidebarWidth(600.0);
      expect(appState.sidebarWidth, equals(500.0)); // Clamped to max
      
      appState.setSidebarWidth(300.0);
      expect(appState.sidebarWidth, equals(300.0)); // Valid value
      
      // Test bottom panel height constraints  
      appState.setBottomPanelHeight(50.0);
      expect(appState.bottomPanelHeight, equals(100.0)); // Clamped to min
      
      appState.setBottomPanelHeight(500.0);
      expect(appState.bottomPanelHeight, equals(400.0)); // Clamped to max
    });

    test('AppStateManager handles errors properly', () async {
      final serviceLocator = ServiceLocator.instance;
      final appState = serviceLocator.get<AppStateManager>();
      final eventBus = serviceLocator.get<EventBus>();
      
      var errorEventReceived = false;
      eventBus.subscribe<ErrorEvent>((event) {
        errorEventReceived = true;
      });
      
      // Set error
      appState.setError('Test error');
      
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(appState.lastError, equals('Test error'));
      expect(errorEventReceived, isTrue);
      
      // Clear error
      appState.clearError();
      expect(appState.lastError, isNull);
    });
  });
}

// Import the events from AppStateManager instead of redefining them