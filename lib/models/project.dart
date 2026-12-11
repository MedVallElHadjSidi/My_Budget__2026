class Project {
  final String? id;
  final String name;

  Project({this.id, required this.name});

  Map<String, dynamic> toMap() => {'name': name};

  factory Project.fromMap(String id, Map<String, dynamic> m) => Project(
        id: id,
        name: (m['name'] ?? '') as String,
      );
}
