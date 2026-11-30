/// Null-safe model representing an anime item from the Kitsu API.
class Anime {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String rating;
  final int? episodeCount;

  const Anime({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.rating,
    required this.episodeCount,
  });

  /// Parses a single JSON:API anime resource safely with fallbacks for missing
  /// or null fields.
  factory Anime.fromJson(Map<String, dynamic> data) {
    final rawId = data["id"]?.toString().trim() ?? "";
    if (rawId.isEmpty) {
      throw const FormatException("Anime item is missing an id.");
    }

    final attributes = data["attributes"] is Map
        ? Map<String, dynamic>.from(data["attributes"] as Map)
        : const <String, dynamic>{};

    final rawTitle = attributes["canonicalTitle"]?.toString().trim();
    final title = (rawTitle != null && rawTitle.isNotEmpty)
        ? rawTitle
        : "Untitled";

    final rawDesc = attributes["description"]?.toString().trim();
    final description = (rawDesc != null && rawDesc.isNotEmpty)
        ? rawDesc
        : "No description";

    final rawRating = attributes["averageRating"]?.toString().trim();
    final rating = (rawRating != null && rawRating.isNotEmpty)
        ? rawRating
        : "N/A";

    final rawEpisodes = attributes["episodeCount"];
    final int? episodeCount = rawEpisodes is int
        ? rawEpisodes
        : (rawEpisodes is num ? rawEpisodes.toInt() : null);

    final imageUrl = _extractPosterUrl(attributes["posterImage"]);

    return Anime(
      id: rawId,
      title: title,
      description: description,
      imageUrl: imageUrl,
      rating: rating,
      episodeCount: episodeCount,
    );
  }

  static String? _extractPosterUrl(dynamic posterImage) {
    if (posterImage is! Map) return null;
    for (final key in const ["medium", "small", "large", "original", "tiny"]) {
      final url = posterImage[key]?.toString().trim();
      if (url != null && url.isNotEmpty) {
        return url;
      }
    }
    return null;
  }
}
