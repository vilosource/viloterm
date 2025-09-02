import 'package:flutter_riverpod/flutter_riverpod.dart';

class LayoutState {
  final bool showSidebar;
  final bool showBottomPanel;
  final bool showRightPanel;
  final double sidebarWidth;
  final double bottomPanelHeight;
  final double rightPanelWidth;

  const LayoutState({
    this.showSidebar = true,
    this.showBottomPanel = false,
    this.showRightPanel = false,
    this.sidebarWidth = 250,
    this.bottomPanelHeight = 200,
    this.rightPanelWidth = 250,
  });

  LayoutState copyWith({
    bool? showSidebar,
    bool? showBottomPanel,
    bool? showRightPanel,
    double? sidebarWidth,
    double? bottomPanelHeight,
    double? rightPanelWidth,
  }) {
    return LayoutState(
      showSidebar: showSidebar ?? this.showSidebar,
      showBottomPanel: showBottomPanel ?? this.showBottomPanel,
      showRightPanel: showRightPanel ?? this.showRightPanel,
      sidebarWidth: sidebarWidth ?? this.sidebarWidth,
      bottomPanelHeight: bottomPanelHeight ?? this.bottomPanelHeight,
      rightPanelWidth: rightPanelWidth ?? this.rightPanelWidth,
    );
  }
}

class LayoutNotifier extends StateNotifier<LayoutState> {
  LayoutNotifier() : super(const LayoutState());

  void toggleSidebar() {
    state = state.copyWith(showSidebar: !state.showSidebar);
  }

  void toggleBottomPanel() {
    state = state.copyWith(showBottomPanel: !state.showBottomPanel);
  }

  void toggleRightPanel() {
    state = state.copyWith(showRightPanel: !state.showRightPanel);
  }

  void setSidebarWidth(double width) {
    state = state.copyWith(sidebarWidth: width);
  }

  void setBottomPanelHeight(double height) {
    state = state.copyWith(bottomPanelHeight: height);
  }

  void setRightPanelWidth(double width) {
    state = state.copyWith(rightPanelWidth: width);
  }
}

final layoutProvider = StateNotifierProvider<LayoutNotifier, LayoutState>((ref) {
  return LayoutNotifier();
});