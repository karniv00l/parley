import '../core/json.dart';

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
    this.createAt = 0,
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
  final int createAt;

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
    'create_at': createAt,
  };

  factory MmFileInfo.fromJson(Map<String, dynamic> json) {
    return MmFileInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      extension: json['extension'] as String? ?? '',
      size: asInt(json['size']),
      mimeType: json['mime_type'] as String? ?? '',
      width: asInt(json['width']),
      height: asInt(json['height']),
      hasPreviewImage: json['has_preview_image'] == true,
      miniPreview: json['mini_preview'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      postId: json['post_id'] as String? ?? '',
      createAt: asInt(json['create_at']),
    );
  }
}
