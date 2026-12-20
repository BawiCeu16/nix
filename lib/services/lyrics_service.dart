import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/services/background_worker.dart';

/// Single line of synchronized lyrics with timestamp.
class LyricLine {
  final Duration time;
  final String text;

  LyricLine(this.time, this.text);
}

final RegExp _isolateLrcTimestampRegex = RegExp(
  r'\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]',
);
final RegExp _isolateLrcOffsetRegex = RegExp(
  r'^\s*\[offset:\s*([+-]?\d+)\s*\]\s*$',
  caseSensitive: false,
);
final RegExp _isolateInlineTagRegex = RegExp(
  r'<\d+:\d{2}(?:[.:]\d{1,3})?>',
);
final RegExp _isolateMetadataTagRegex = RegExp(
  r'^\s*\[(?:ar|ti|al|au|by|length|re|ve):[^\]]*\]\s*$',
  caseSensitive: false,
);
final RegExp _isolateLineSplitRegex = RegExp(r'\r?\n');

/// Parses synchronized LRC formatted text in any isolate.
List<LyricLine> parseLrcInIsolate(String lrc) {
  final lines = lrc.split(_isolateLineSplitRegex);
  final List<LyricLine> parsedLines = [];
  int offsetMs = 0;

  for (final rawLine in lines) {
    final offsetMatch = _isolateLrcOffsetRegex.firstMatch(rawLine);
    if (offsetMatch != null) {
      offsetMs = int.tryParse(offsetMatch.group(1)!) ?? 0;
      continue;
    }
    if (_isolateMetadataTagRegex.hasMatch(rawLine)) {
      continue;
    }

    final matches = _isolateLrcTimestampRegex.allMatches(rawLine).toList();
    if (matches.isEmpty) continue;

    final text = rawLine
        .replaceAll(_isolateLrcTimestampRegex, '')
        .replaceAll(_isolateInlineTagRegex, '')
        .trim();
    if (text.isEmpty) continue;

    for (final match in matches) {
      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final fracStr = match.group(3);
      int milliseconds = 0;
      if (fracStr != null && fracStr.isNotEmpty) {
        final parsedFrac = int.parse(fracStr);
        if (fracStr.length == 1) {
          milliseconds = parsedFrac * 100;
        } else if (fracStr.length == 2) {
          milliseconds = parsedFrac * 10;
        } else {
          milliseconds = parsedFrac;
        }
      }

      final totalMs = math.max(
        0,
        (minutes * 60 + seconds) * 1000 + milliseconds + offsetMs,
      );
      parsedLines.add(LyricLine(Duration(milliseconds: totalMs), text));
    }
  }

  parsedLines.sort((a, b) => a.time.compareTo(b.time));
  return parsedLines;
}

Map<String, dynamic> _decodeLyricsMapInIsolate(String body) {
  return Map<String, dynamic>.from(json.decode(body) as Map);
}

Map<String, dynamic>? _pickFirstSearchResultInIsolate(String body) {
  final List searchData = json.decode(body) as List;
  if (searchData.isEmpty) return null;
  return Map<String, dynamic>.from(searchData.first as Map);
}

List<dynamic> _decodeSearchListInIsolate(String body) {
  return json.decode(body) as List<dynamic>;
}

/// Encapsulates LRCLIB API network fetching, LRC string parsing, title cleaning, and offline Hive caching.
class LyricsService {
  static const Duration _requestTimeout = Duration(seconds: 12);
  static const Map<String, String> _requestHeaders = {
    'User-Agent': 'NixMusicPlayer/1.0 (https://github.com/nix)',
  };
  static final RegExp _emptyParensRegex = RegExp(r'\(\s*\)');
  static final RegExp _emptyBracketsRegex = RegExp(r'\[\s*\]');

  static const int _maxMemoryCacheEntries = 50;
  static const int _maxNotFoundEntries = 100;

  http.Client? _httpClient;
  http.Client get _client => _httpClient ??= http.Client();
  final Map<String, Map<String, dynamic>> _memoryCache = {};
  final Set<String> _notFoundKeys = {};

  /// Fetches lyrics for a track, checking local cache first, then LRCLIB API.
  Future<Map<String, dynamic>?> fetchLyrics(
    Track track, {
    required bool saveOffline,
  }) async {
    final cacheKey = getCacheKey(track.title, track.artist);

    // Check in-memory and Hive cache first
    final cachedData = getCachedLyrics(cacheKey);
    if (cachedData != null) {
      return cachedData;
    }
    if (_notFoundKeys.contains(cacheKey)) {
      return null;
    }

    final title = cleanTitle(track.title, track.artist);
    final queryParams = {
      'track_name': title,
      'artist_name': track.artist,
      'album_name': track.album,
      'duration': (track.duration ~/ 1000).toString(),
    };

    try {
      final uri = Uri.parse(
        'https://lrclib.net/api/get',
      ).replace(queryParameters: queryParams);
      final response = await _client
          .get(uri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body.length > 1024
            ? await BackgroundWorker.run(
                _decodeLyricsMapInIsolate,
                response.body,
              )
            : _decodeLyricsMapInIsolate(response.body);
        _putInMemoryCache(cacheKey, data);
        if (saveOffline) {
          saveLyricsToCache(cacheKey, data);
        }
        return data;
      }

      // Fallback search if exact get fails
      final searchUri = Uri.parse(
        'https://lrclib.net/api/search',
      ).replace(queryParameters: queryParams);
      final searchResponse = await _client
          .get(searchUri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (searchResponse.statusCode == 200) {
        final Map<String, dynamic>? firstResult =
            searchResponse.body.length > 1024
            ? await BackgroundWorker.run(
                _pickFirstSearchResultInIsolate,
                searchResponse.body,
              )
            : _pickFirstSearchResultInIsolate(searchResponse.body);
        if (firstResult != null) {
          _putInMemoryCache(cacheKey, firstResult);
          if (saveOffline) {
            saveLyricsToCache(cacheKey, firstResult);
          }
          return firstResult;
        }
      }

      // Record negative hit in session memory to avoid repeated 12s network timeouts
      if (_notFoundKeys.length >= _maxNotFoundEntries) {
        _notFoundKeys.remove(_notFoundKeys.first);
      }
      _notFoundKeys.add(cacheKey);
    } catch (e) {
      debugPrint('Error fetching lyrics from LRCLIB: $e');
    }

    return null;
  }

  /// Searches for lyrics by a raw query string.
  Future<List<dynamic>?> searchLyrics(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    try {
      final queryParams = {'q': trimmed};
      final searchUri = Uri.parse(
        'https://lrclib.net/api/search',
      ).replace(queryParameters: queryParams);
      final searchResponse = await _client
          .get(searchUri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (searchResponse.statusCode == 200) {
        return searchResponse.body.length > 1024
            ? await BackgroundWorker.run(
                _decodeSearchListInIsolate,
                searchResponse.body,
              )
            : _decodeSearchListInIsolate(searchResponse.body);
      }
    } catch (e) {
      debugPrint('Error searching lyrics: $e');
    }
    return null;
  }

  /// Parses synchronized LRC formatted text into chronologically sorted [LyricLine]s.
  ///
  /// Handles multiple timestamps per line (`[00:12.00][01:05.50]Text`), `[offset:ms]`
  /// metadata tags, optional centisecond/millisecond/decisecond precision, and inline
  /// karaoke word tags (`<00:12.34>`).
  List<LyricLine> parseLrc(String lrc) {
    return parseLrcInIsolate(lrc);
  }

  /// Offloads larger LRC parsing payloads to the background worker isolate.
  Future<List<LyricLine>> parseLrcAsync(String lrc) async {
    if (lrc.length <= 800) {
      return parseLrcInIsolate(lrc);
    }
    return BackgroundWorker.run(parseLrcInIsolate, lrc);
  }

  /// Sanitizes song title by removing repetitive artist names and bracketed noise.
  String cleanTitle(String title, String? artist) {
    if (artist == null || artist.isEmpty) return title;
    String cleaned = title;

    final lowerTitle = title.toLowerCase();
    final lowerArtist = artist.toLowerCase();

    if (lowerTitle.contains(lowerArtist)) {
      final regex = RegExp(
        r'\s*[-\u2010-\u2015]\s*' +
            RegExp.escape(artist) +
            r'|\s*' +
            RegExp.escape(artist) +
            r'\s*[-\u2010-\u2015]\s*',
        caseSensitive: false,
      );
      if (regex.hasMatch(cleaned)) {
        cleaned = cleaned.replaceAll(regex, '');
      } else {
        final regex2 = RegExp(RegExp.escape(artist), caseSensitive: false);
        cleaned = cleaned.replaceAll(regex2, '').trim();
      }
    }

    cleaned = cleaned.replaceAll(_emptyParensRegex, '').trim();
    cleaned = cleaned.replaceAll(_emptyBracketsRegex, '').trim();

    return cleaned.isNotEmpty ? cleaned : title;
  }

  /// Generates a standardized cache key.
  String getCacheKey(String title, String? artist) {
    return "${title.toLowerCase().trim()}_${(artist ?? '').toLowerCase().trim()}";
  }

  void _putInMemoryCache(String key, Map<String, dynamic> data) {
    _notFoundKeys.remove(key);
    if (_memoryCache.containsKey(key)) {
      _memoryCache.remove(key);
    } else if (_memoryCache.length >= _maxMemoryCacheEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
    _memoryCache[key] = data;
  }

  /// Retrieves cached lyrics map from memory or Hive if present.
  Map<String, dynamic>? getCachedLyrics(String cacheKey) {
    if (_memoryCache.containsKey(cacheKey)) {
      final cached = _memoryCache.remove(cacheKey)!;
      _memoryCache[cacheKey] = cached;
      return cached;
    }
    if (!Hive.isBoxOpen(HiveKeys.lyricsBox)) return null;
    final box = Hive.box(HiveKeys.lyricsBox);

    if (box.containsKey(cacheKey)) {
      try {
        final cachedValue = box.get(cacheKey);
        if (cachedValue != null) {
          final parsed = Map<String, dynamic>.from(
            cachedValue is String ? json.decode(cachedValue) : cachedValue,
          );
          _putInMemoryCache(cacheKey, parsed);
          return parsed;
        }
      } catch (e) {
        debugPrint('Error reading lyrics cache for $cacheKey: $e');
      }
    }
    return null;
  }

  /// Persists lyrics JSON to the in-memory and Hive caches.
  void saveLyricsToCache(String cacheKey, Map<String, dynamic> data) {
    _putInMemoryCache(cacheKey, data);
    if (!Hive.isBoxOpen(HiveKeys.lyricsBox)) return;
    Hive.box(HiveKeys.lyricsBox).put(cacheKey, json.encode(data));
  }
}
