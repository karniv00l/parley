class MmAttachment {
  const MmAttachment({
    this.fallback = '',
    this.color = '',
    this.pretext = '',
    this.authorName = '',
    this.title = '',
    this.titleLink = '',
    this.text = '',
    this.footer = '',
    this.imageUrl = '',
    this.thumbUrl = '',
    this.fields = const [],
  });

  final String fallback;
  final String color;
  final String pretext;
  final String authorName;
  final String title;
  final String titleLink;
  final String text;
  final String footer;
  final String imageUrl;
  final String thumbUrl;
  final List<MmAttachmentField> fields;

  factory MmAttachment.fromJson(Map<String, dynamic> json) {
    return MmAttachment(
      fallback: json['fallback'] as String? ?? '',
      color: json['color'] as String? ?? '',
      pretext: json['pretext'] as String? ?? '',
      authorName: json['author_name'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleLink: json['title_link'] as String? ?? '',
      text: json['text'] as String? ?? '',
      footer: json['footer'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      thumbUrl: json['thumb_url'] as String? ?? '',
      fields: (json['fields'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MmAttachmentField.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MmAttachmentField {
  const MmAttachmentField({
    this.title = '',
    this.value = '',
    this.short = false,
  });

  final String title;
  final String value;
  final bool short;

  factory MmAttachmentField.fromJson(Map<String, dynamic> json) {
    return MmAttachmentField(
      title: json['title'] as String? ?? '',
      value: '${json['value'] ?? ''}',
      short: json['short'] == true,
    );
  }
}
