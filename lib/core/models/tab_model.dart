/// Model representing a tab in the application
class TabModel {
  final String id;
  final String title;
  final String contentType;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  bool isModified;
  bool isPinned;
  
  TabModel({
    required this.id,
    required this.title,
    required this.contentType,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    this.isModified = false,
    this.isPinned = false,
  }) : metadata = metadata ?? {},
       createdAt = createdAt ?? DateTime.now();
  
  TabModel copyWith({
    String? id,
    String? title,
    String? contentType,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    bool? isModified,
    bool? isPinned,
  }) {
    return TabModel(
      id: id ?? this.id,
      title: title ?? this.title,
      contentType: contentType ?? this.contentType,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      isModified: isModified ?? this.isModified,
      isPinned: isPinned ?? this.isPinned,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'contentType': contentType,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
      'isModified': isModified,
      'isPinned': isPinned,
    };
  }
  
  factory TabModel.fromJson(Map<String, dynamic> json) {
    return TabModel(
      id: json['id'] as String,
      title: json['title'] as String,
      contentType: json['contentType'] as String,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      isModified: json['isModified'] as bool? ?? false,
      isPinned: json['isPinned'] as bool? ?? false,
    );
  }
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TabModel &&
          runtimeType == other.runtimeType &&
          id == other.id;
  
  @override
  int get hashCode => id.hashCode;
}