import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'studio_model.dart';

/// Logs only in debug builds — these are fairly verbose (they used to
/// include the full response body length on every call), and `print`
/// isn't free: skip it entirely in release.
void _log(Object message) {
  if (kDebugMode) {
    // ignore: avoid_print
    print(message);
  }
}

/// Runs on a background isolate via [compute] so decoding/parsing the
/// (sometimes 100KB+, 200+ item) Studio response doesn't block the UI
/// thread — the actual cause of jank on slower devices when this tab
/// is opened, not the network call itself.
List<StudioContent> _decodeStudioResponse(String body) {
  final dynamic decoded = jsonDecode(body);
  return StudioApi._parseResponse(decoded);
}

class StudioApi {
  static const String baseUrl =
      'https://api.pdftoolcenter.com';

  static const String studioEndpoint =
      '/api/v1/trailers';

  static Future<List<StudioContent>>
  getStudioContent({
    String type = 'hitv',
  }) async {
    final Uri url = Uri.parse(
      '$baseUrl$studioEndpoint',
    );

    _log('==========================================');
    _log('STUDIO API REQUEST');
    _log('URL: $url');
    _log('BODY: ${jsonEncode({'type': type})}');
    _log('==========================================');

    final response = await http
        .post(
      url,
      headers: {
        'Content-Type':
        'application/json',
        'Accept':
        'application/json',
      },
      body: jsonEncode({
        'type': type,
      }),
    )
        .timeout(
      const Duration(
        seconds: 30,
      ),
    );

    _log('==========================================');
    _log('STUDIO API RESPONSE');
    _log('STATUS: ${response.statusCode}');
    _log('CONTENT-TYPE: ${response.headers['content-type']}');
    _log('BODY LENGTH: ${response.body.length}');
    _log('==========================================');

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Studio API Error ${response.statusCode}\n'
            '${_cleanResponse(response.body)}',
      );
    }

    final String body =
    response.body.trim();

    if (body.isEmpty) {
      throw Exception(
        'Studio API returned empty response.',
      );
    }

    if (_looksLikeHtml(body)) {
      throw Exception(
        'Studio API returned HTML instead of JSON.',
      );
    }

    final List<StudioContent> result;

    try {
      // Off the main isolate: decoding + building ~245 StudioContent
      // objects from a 100KB+ JSON body is the actual jank source,
      // not the network wait.
      result = await compute(_decodeStudioResponse, body);
    } catch (e) {
      throw Exception(
        'Invalid JSON response from Studio API.\n'
            '${_cleanResponse(body)}',
      );
    }

    _log('STUDIO TOTAL ITEMS: ${result.length}');

    return result;
  }

  static List<StudioContent> _parseResponse(
      dynamic json,
      ) {
    if (json is! Map) {
      return [];
    }

    final dynamic data =
    json['data'];

    if (data is! Map) {
      return [];
    }

    // =====================================================
    // ACTUAL API:
    //
    // "data": {
    //   "hitv": [
    //      {...},
    //      {...}
    //   ]
    // }
    // =====================================================

    final dynamic hitv =
    data['hitv'];

    if (hitv is List) {
      final List<StudioContent> result = [];

      for (final item in hitv) {
        if (item is Map) {
          result.add(
            StudioContent.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }

      return result;
    }

    return [];
  }

  static bool _looksLikeHtml(
      String value,
      ) {
    final text =
    value.trim().toLowerCase();

    return text.startsWith(
      '<!doctype',
    ) ||
        text.startsWith(
          '<html',
        ) ||
        text.startsWith(
          '<head',
        ) ||
        text.startsWith(
          '<body',
        ) ||
        text.contains(
          '<html',
        );
  }

  static String _cleanResponse(
      String value,
      ) {
    final text =
    value.trim();

    if (text.length <= 500) {
      return text;
    }

    return '${text.substring(0, 500)}...';
  }
}