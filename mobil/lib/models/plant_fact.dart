/// Sozlesme 4.10: GET /facts/today
class PlantFact {
  final int id;
  final String title;
  final String content;
  final String? category;

  const PlantFact({
    required this.id,
    required this.title,
    required this.content,
    this.category,
  });

  factory PlantFact.fromJson(Map<String, dynamic> j) => PlantFact(
        id: (j['id'] as num).toInt(),
        title: j['title'] ?? '',
        content: j['content'] ?? '',
        category: j['category'],
      );
}
