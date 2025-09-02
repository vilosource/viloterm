import '../services/interfaces/layout_service.dart';

/// Model representing a pane in the layout
class PaneModel {
  final String id;
  final SplitDirection? direction;
  final double ratio;
  final List<PaneModel> children;
  final String? contentId;
  bool isFocused;
  
  PaneModel({
    required this.id,
    this.direction,
    this.ratio = 0.5,
    List<PaneModel>? children,
    this.contentId,
    this.isFocused = false,
  }) : children = children ?? [];
  
  bool get isLeaf => children.isEmpty;
  
  PaneModel copyWith({
    String? id,
    SplitDirection? direction,
    double? ratio,
    List<PaneModel>? children,
    String? contentId,
    bool? isFocused,
  }) {
    return PaneModel(
      id: id ?? this.id,
      direction: direction ?? this.direction,
      ratio: ratio ?? this.ratio,
      children: children ?? this.children,
      contentId: contentId ?? this.contentId,
      isFocused: isFocused ?? this.isFocused,
    );
  }
}

/// Model representing the overall layout
class LayoutModel {
  final String id;
  final String name;
  final List<PaneModel> panes;
  final Map<String, dynamic> metadata;
  
  LayoutModel({
    required this.id,
    required this.name,
    List<PaneModel>? panes,
    Map<String, dynamic>? metadata,
  }) : panes = panes ?? [PaneModel(id: 'main')],
       metadata = metadata ?? {};
  
  LayoutModel copyWith({
    String? id,
    String? name,
    List<PaneModel>? panes,
    Map<String, dynamic>? metadata,
  }) {
    return LayoutModel(
      id: id ?? this.id,
      name: name ?? this.name,
      panes: panes ?? this.panes,
      metadata: metadata ?? this.metadata,
    );
  }
}