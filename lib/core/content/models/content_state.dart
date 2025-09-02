/// Status of content
enum ContentStatus {
  loading,
  ready,
  error,
  saving,
  reloading,
}

/// State of content in a content provider
class ContentState {
  final ContentStatus status;
  final bool hasUnsavedChanges;
  final String? errorMessage;
  final Map<String, dynamic> metadata;

  const ContentState({
    required this.status,
    this.hasUnsavedChanges = false,
    this.errorMessage,
    this.metadata = const {},
  });

  /// Create a copy with updated values
  ContentState copyWith({
    ContentStatus? status,
    bool? hasUnsavedChanges,
    String? errorMessage,
    Map<String, dynamic>? metadata,
  }) {
    return ContentState(
      status: status ?? this.status,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      errorMessage: errorMessage ?? this.errorMessage,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Check if content is in a loading state
  bool get isLoading => status == ContentStatus.loading || status == ContentStatus.reloading;

  /// Check if content is ready for interaction
  bool get isReady => status == ContentStatus.ready;

  /// Check if content has an error
  bool get hasError => status == ContentStatus.error;
}