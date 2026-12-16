import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';

/// Single line of synchronized lyrics with timestamp.
class LyricLine {
  final Duration time;
  final String text;

  LyricLine(this.time, this.text);
}

/// Encapsulates LRCLIB API network fetching, LRC string parsing, title cleaning, and offline Hive caching.
class LyricsService {
  static const Duration _requestTimeout = Duration(seconds: 12);
  static const Map<String, String> _requestHeaders = {
    'User-Agent': 'NixMusicPlayer/1.0 (https://github.com/nix)',
  };
  static final RegExp _lrcTimestampRegex = RegExp(
    r'\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]',
  );
  static final RegExp _lrcOffsetRegex = RegExp(
    r'^\s*\[offset:\s*([+-]?\d+)\s*\]\s*$',
    caseSensitive: false,
  );
  static final RegExp _inlineTagRegex = RegExp(
    r'<\d+:\d{2}(?:[.:]\d{1,3})?>',
  );
  static final RegExp _metadataTagRegex = RegExp(
    r'^\s*\[(?:ar|ti|al|au|by|length|re|ve):[^\]]*\]\s*$',
    caseSensitive: false,
  );

  /// Fetches lyrics for a track, checking local Hive cache first, then LRCLIB API.
  Future<Map<String, dynamic>?> fetchLyrics(
    Track track, {
    required bool saveOffline,
  }) async {
    final cacheKey = getCacheKey(track.title, track.artist);

    // Check Hive cache first
    final cachedData = getCachedLyrics(cacheKey);
    if (cachedData != null) {
      return cachedData;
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
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (saveOffline) {
          saveLyricsToCache(cacheKey, data);
        }
        return data;
      }

      // Fallback search if exact get fails
      final searchUri = Uri.parse(
        'https://lrclib.net/api/search',
      ).replace(queryParameters: queryParams);
      final searchResponse = await http
          .get(searchUri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (searchResponse.statusCode == 200) {
        final List searchData = json.decode(searchResponse.body);
        if (searchData.isNotEmpty) {
          final Map<String, dynamic> firstResult = Map<String, dynamic>.from(
            searchData.first,
          );
          if (saveOffline) {
            saveLyricsToCache(cacheKey, firstResult);
          }
          return firstResult;
        }
      }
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
      final searchResponse = await http
          .get(searchUri, headers: _requestHeaders)
          .timeout(_requestTimeout);

      if (searchResponse.statusCode == 200) {
        return json.decode(searchResponse.body) as List<dynamic>;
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
    final lines = lrc.split(RegExp(r'\r?\n'));
    final List<LyricLine> parsedLines = [];
    int offsetMs = 0;

    for (final rawLine in lines) {
      final offsetMatch = _lrcOffsetRegex.firstMatch(rawLine);
      if (offsetMatch != null) {
        offsetMs = int.tryParse(offsetMatch.group(1)!) ?? 0;
        continue;
      }
      if (_metadataTagRegex.hasMatch(rawLine)) {
        continue;
      }

      final matches = _lrcTimestampRegex.allMatches(rawLine).toList();
      if (matches.isEmpty) continue;

      final text = rawLine
          .replaceAll(_lrcTimestampRegex, '')
          .replaceAll(_inlineTagRegex, '')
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
        parsedLines.add(
          LyricLine(Duration(milliseconds: totalMs), text),
        );
      }
    }

    parsedLines.sort((a, b) => a.time.compareTo(b.time));
    return parsedLines;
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

    cleaned = cleaned.replaceAll(RegExp(r'\(\s*\)'), '').trim();
    cleaned = cleaned.replaceAll(RegExp(r'\[\s*\]'), '').trim();

    return cleaned.isNotEmpty ? cleaned : title;
  }

  /// Generates a standardized cache key.
  String getCacheKey(String title, String? artist) {
    return "${title.toLowerCase().trim()}_${(artist ?? '').toLowerCase().trim()}";
  }

  /// Retrieves cached lyrics map from Hive if present.
  Map<String, dynamic>? getCachedLyrics(String cacheKey) {
    if (!Hive.isBoxOpen(HiveKeys.lyricsBox)) return null;
    final box = Hive.box(HiveKeys.lyricsBox);

    if (box.containsKey(cacheKey)) {
      try {
        final cachedValue = box.get(cacheKey);
        if (cachedValue != null) {
          return Map<String, dynamic>.from(
            cachedValue is String ? json.decode(cachedValue) : cachedValue,
          );
        }
      } catch (e) {
        debugPrint('Error reading lyrics cache for $cacheKey: $e');
      }
    }
    return null;
  }

  /// Persists lyrics JSON to the Hive cache box.
  void saveLyricsToCache(String cacheKey, Map<String, dynamic> data) {
    if (!Hive.isBoxOpen(HiveKeys.lyricsBox)) return;
    Hive.box(HiveKeys.lyricsBox).put(cacheKey, json.encode(data));
  }
}
