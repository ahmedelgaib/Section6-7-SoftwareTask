import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/anime.dart';

/// Paginated response from the Kitsu anime endpoint.
class AnimePageResult {
  final List<Anime> animes;
  final bool hasMore;
  final int totalCount;

  const AnimePageResult({
    required this.animes,
    required this.hasMore,
    required this.totalCount,
  });
}

/// Service responsible for fetching anime data from Kitsu.
class AnimeService {
  AnimeService._();

  static const int pageLimit = 20;
  static const String _fields =
      "canonicalTitle,description,averageRating,posterImage,episodeCount";

  /// Fetches a page of anime, optionally filtered by [searchQuery] or [status].
  static Future<AnimePageResult> getAnimeList({
    int offset = 0,
    String? searchQuery,
    String? status,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        "page[limit]": pageLimit,
        "page[offset]": offset,
        "fields[anime]": _fields,
      };

      final trimmedQuery = searchQuery?.trim() ?? "";
      if (trimmedQuery.isNotEmpty) {
        queryParameters["filter[text]"] = trimmedQuery;
      }

      if (status != null && status.isNotEmpty) {
        queryParameters["filter[status]"] = status;
      }

      final response = await ApiClient.dio.get(
        "/anime",
        queryParameters: queryParameters,
      );

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const ApiException("Failed to read data from the server.");
      }

      final animes = _parseAnimeList(body["data"]);
      final links = body["links"] is Map ? body["links"] as Map : const {};
      final meta = body["meta"] is Map ? body["meta"] as Map : const {};

      final hasMore = links["next"] != null;
      final rawCount = meta["count"];
      final totalCount = rawCount is int
          ? rawCount
          : (rawCount is num ? rawCount.toInt() : animes.length);

      return AnimePageResult(
        animes: animes,
        hasMore: hasMore,
        totalCount: totalCount,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException("Failed to read data from the server.");
    }
  }

  /// Fetches multiple anime by their [ids] in a single request.
  static Future<List<Anime>> getAnimeByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];

    try {
      final response = await ApiClient.dio.get(
        "/anime",
        queryParameters: {
          "filter[id]": ids.join(","),
          "page[limit]": pageLimit,
          "fields[anime]": _fields,
        },
      );

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const ApiException("Failed to read data from the server.");
      }

      return _parseAnimeList(body["data"]);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException("Failed to read data from the server.");
    }
  }

  static List<Anime> _parseAnimeList(dynamic rawData) {
    if (rawData is! List) {
      throw const ApiException("Failed to read data from the server.");
    }

    final List<Anime> animes = [];
    for (final item in rawData) {
      if (item is! Map) continue;
      try {
        animes.add(Anime.fromJson(Map<String, dynamic>.from(item)));
      } catch (_) {
        // One broken anime item must never break the whole page.
      }
    }
    return animes;
  }
}
