class RoomComment {
  const RoomComment({
    required this.pseudo,
    required this.position,
    required this.text,
  });

  final String pseudo;
  final int position;
  final String text;

  factory RoomComment.fromJson(Map<String, Object?> json) => RoomComment(
    pseudo: json['pseudo'] as String? ?? 'Anonyme',
    position: (json['position'] as num?)?.toInt() ?? 0,
    text: json['text'] as String? ?? '',
  );
}
