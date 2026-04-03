// lib/models/saved_keyword.dart

class SavedKeyword {
  final String keyword;
  final bool alertEnabled;
  final List<String> sources;
  final DateTime savedAt;

  const SavedKeyword({
    required this.keyword,
    this.alertEnabled = true,
    this.sources = const ['World Bank', 'TED Europa'],
    required this.savedAt,
  });

  SavedKeyword copyWith({bool? alertEnabled}) => SavedKeyword(
        keyword:      keyword,
        alertEnabled: alertEnabled ?? this.alertEnabled,
        sources:      sources,
        savedAt:      savedAt,
      );

  // Serialise to/from JSON string for SharedPreferences
  Map<String, dynamic> toJson() => {
        'keyword':      keyword,
        'alertEnabled': alertEnabled,
        'sources':      sources,
        'savedAt':      savedAt.toIso8601String(),
      };

  factory SavedKeyword.fromJson(Map<String, dynamic> json) => SavedKeyword(
        keyword:      json['keyword'] as String,
        alertEnabled: json['alertEnabled'] as bool? ?? true,
        sources:      List<String>.from(json['sources'] as List? ?? ['World Bank', 'TED Europa']),
        savedAt:      DateTime.parse(json['savedAt'] as String),
      );
}