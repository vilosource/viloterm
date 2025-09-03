import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/service_locator.dart';
import '../core/state/app_state_manager.dart';
import '../core/models/tab_model.dart';

/// Provider for the centralized AppStateManager
final appStateProvider = ChangeNotifierProvider<AppStateManager>((ref) {
  // Get the AppStateManager from the service locator
  // It should already be initialized by AppInitializer
  return ServiceLocator.instance.get<AppStateManager>();
});

/// Provider for the list of tabs
final tabsProvider = Provider<List<TabModel>>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.tabs;
});

/// Provider for the active tab
final activeTabProvider = Provider<TabModel?>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.activeTab;
});

/// Provider for the active tab ID
final activeTabIdProvider = Provider<String?>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.activeTabId;
});

/// Provider for UI state - sidebar visibility
final showSidebarProvider = Provider<bool>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.showSidebar;
});

/// Provider for UI state - bottom panel visibility
final showBottomPanelProvider = Provider<bool>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.showBottomPanel;
});

/// Provider for theme - dark mode
final isDarkModeProvider = Provider<bool>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.isDarkMode;
});

/// Provider for font settings
final fontSizeProvider = Provider<double>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.fontSize;
});

final fontFamilyProvider = Provider<String>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.fontFamily;
});

/// Provider for loading state
final isLoadingProvider = Provider<bool>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.isLoading;
});

/// Provider for error state
final lastErrorProvider = Provider<String?>((ref) {
  final appState = ref.watch(appStateProvider);
  return appState.lastError;
});