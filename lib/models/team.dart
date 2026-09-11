class MmTeam {
  const MmTeam({
    required this.id,
    required this.name,
    required this.displayName,
    this.description = '',
    this.type = 'O',
  });

  final String id;
  final String name;
  final String displayName;
  final String description;
  final String type;

  factory MmTeam.fromJson(Map<String, dynamic> json) {
    return MmTeam(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      type: json['type'] as String? ?? 'O',
    );
  }
}
