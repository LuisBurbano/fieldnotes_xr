class Note {
  final String id;
  final String title;
  final String? description;
  final DateTime createdAt;
  final double? lat;
  final double? lon;
  final String? imagePath;
  final bool completed;          // 👈 nuevo
  final DateTime? dueDate;       // 👈 nuevo

  Note({
    required this.id,
    required this.title,
    required this.createdAt,
    this.description,
    this.lat,
    this.lon,
    this.imagePath,
    this.completed = false,      // 👈 por defecto
    this.dueDate,
  });

  Note copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? createdAt,
    double? lat,
    double? lon,
    String? imagePath,
    bool? completed,
    DateTime? dueDate,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      imagePath: imagePath ?? this.imagePath,
      completed: completed ?? this.completed,
      dueDate: dueDate ?? this.dueDate,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
    'lat': lat,
    'lon': lon,
    'imagePath': imagePath,
    'completed': completed,
    'dueDate': dueDate?.toIso8601String(),
  };

  factory Note.fromMap(Map<String, dynamic> map) => Note(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String?,
    createdAt: DateTime.parse(map['createdAt'] as String),
    lat: (map['lat'] as num?)?.toDouble(),
    lon: (map['lon'] as num?)?.toDouble(),
    imagePath: map['imagePath'] as String?,
    completed: (map['completed'] as bool?) ?? false,                 // 👈 back-compat
    dueDate: (map['dueDate'] != null) ? DateTime.parse(map['dueDate']) : null,
  );
}
