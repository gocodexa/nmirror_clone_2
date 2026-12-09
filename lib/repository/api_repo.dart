import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import '../core/constant.dart';
import '../models/model_movie.dart';

import '../core/exceptions/api_exception.dart';

class HitvRepository {
  HitvRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<ModelDataModel> getHitv() async {
    final uri = Uri.parse(ApiConstants.baseUrl);

    try {
      final response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'x-secret-key': r'app_data@cABM@2sprsgHptT2IRA-v4z=$Hy3Zdgh24!&%fc'
        }
      ).timeout(ApiConstants.timeout);

      print('◆ STATUS: ${response.statusCode}');

      if (response.statusCode == 200) {
        // ── DEBUG: inspect raw response ──────────────────────────────────
        final rawBody = response.body;
        print('◆ RAW (first 500 chars): ${rawBody.length > 500 ? rawBody.substring(0, 500) : rawBody}');

        final decoded = jsonDecode(rawBody);

        // ── Case 1: top-level is a plain List ───────────────────────────
        if (decoded is List) {
          print('◆ TOP-LEVEL TYPE: List  (length=${decoded.length})');
          return ModelDataModel.fromJson({
            'status': 200,
            'success': true,
            'message': 'ok',
            'data': {'hitv': decoded},
          });
        }

        // ── Case 2: top-level is a Map ───────────────────────────────────
        final map = decoded as Map<String, dynamic>;
        print('◆ TOP-LEVEL KEYS: ${map.keys.toList()}');

        final dataField = map['data'];
        print('◆ data field type: ${dataField.runtimeType}');

        // data is a List directly (not nested under "hitv")
        if (dataField is List) {
          print('◆ data IS a List  (length=${dataField.length})');
          return ModelDataModel.fromJson({
            'status': map['status'],
            'success': map['success'],
            'message': map['message'],
            'data': {'hitv': dataField},
          });
        }

        if (dataField is Map) {
          print('◆ data sub-keys: ${(dataField).keys.toList()}');
        }

        // ── Normal path ─────────────────────────────────────────────────
        final model = ModelDataModel.fromJson(map);
        print('◆ Parsed hitv count: ${model.data?.adx ?? 0}');
        return model;
      }

      throw ApiException(
        'Server error (${response.statusCode})',
        statusCode: response.statusCode,
      );
    } on SocketException {
      throw ApiException('No internet connection');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again');
    } on FormatException catch (e) {
      print('◆ FormatException: $e');
      throw ApiException('Invalid response format');
    } catch (e) {
      print('◆ Unexpected error: $e');
      rethrow;
    }
  }

  void dispose() => _client.close();
}
