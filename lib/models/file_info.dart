class MmFileInfo {
  const MmFileInfo({
    required this.id,
    required this.name,
    required this.extension,
    required this.size,
    required this.mimeType,
    this.width = 0,
    this.height = 0,
    this.hasPreviewImage = false,
    this.miniPreview = '',
    this.userId = '',
    this.postId = '',
  });

  final String id;
  final String name;
  final String extension;
  final int size;
  final String mimeType;
  final int width;
  final int height;
  final bool hasPreviewImage;
  final String miniPreview;
  final String userId;
  final String postId;

  bool get isImage =>
      mimeType.startsWith('image/') ||
      const {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'}.contains(extension);

  String get prettySize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(0)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'extension': extension,
    'size': size,
    'mime_type': mimeType,
    'width': width,
    'height': height,
    'has_preview_image': hasPreviewImage,
    'mini_preview': miniPreview,
    'user_id': userId,
    'post_id': postId,
  };

  factory MmFileInfo.fromJson(Map<String, dynamic> json) {
    return MmFileInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      extension: json['extension'] as String? ?? '',
      size: json['size'] is int
          ? json['size'] as int
          : int.tryParse('${json['size']}') ?? 0,
      mimeType: json['mime_type'] as String? ?? '',
      width: json['width'] is int ? json['width'] as int : 0,
      height: json['height'] is int ? json['height'] as int : 0,
      hasPreviewImage: json['has_preview_image'] == true,
      miniPreview: json['mini_preview'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      postId: json['post_id'] as String? ?? '',
    );
  }
}
