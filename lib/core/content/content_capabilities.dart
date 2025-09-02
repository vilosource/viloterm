/// Capabilities that a content provider can support
class ContentCapabilities {
  /// Whether the content can be edited
  final bool editable;
  
  /// Whether the content supports search
  final bool searchable;
  
  /// Whether the content can be printed
  final bool printable;
  
  /// Whether the content can be saved
  final bool saveable;
  
  /// Whether the content can be reloaded
  final bool reloadable;
  
  /// Whether the content has a context menu
  final bool hasContextMenu;
  
  /// Whether the content supports split view
  final bool supportsSplitView;

  const ContentCapabilities({
    this.editable = false,
    this.searchable = false,
    this.printable = false,
    this.saveable = false,
    this.reloadable = false,
    this.hasContextMenu = false,
    this.supportsSplitView = false,
  });

  /// Check if any editing capability is enabled
  bool get hasEditingCapabilities => editable || saveable;

  /// Check if any view capability is enabled  
  bool get hasViewCapabilities => searchable || printable || supportsSplitView;
}