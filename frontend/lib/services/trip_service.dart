import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trip.dart';

class TripService {
  final http.Client _client;

  TripService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers({String? token}) => {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Uri _uri([String path = '']) =>
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.tripsEndpoint}$path');

  Future<List<Trip>> getAllTrips({String? token}) async {
    final res = await _client.get(_uri(), headers: _headers(token: token));
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map<String, dynamic> && decoded['trips'] is List
              ? decoded['trips'] as List
              : (decoded is Map<String, dynamic> && decoded['data'] is List
                  ? decoded['data'] as List
                  : const []));
      return list
          .map((item) => Trip.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    throw Exception('Failed to load trips (${res.statusCode})');
  }

  Future<List<Trip>> getMyTrips({required String token}) async {
    final res = await _client.get(_uri('/mine'), headers: _headers(token: token));
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map<String, dynamic> && decoded['trips'] is List
              ? decoded['trips'] as List
              : (decoded is Map<String, dynamic> && decoded['data'] is List
                  ? decoded['data'] as List
                  : const []));
      return list
          .map((item) => Trip.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    final data = _decodeMap(res.body);
    throw Exception(
        data['message'] ?? 'Failed to load my trips (${res.statusCode})');
  }

  Future<Trip> getTripById(String tripId, {String? token}) async {
    final res =
        await _client.get(_uri('/$tripId'), headers: _headers(token: token));
    final data = _decodeMap(res.body);
    if (res.statusCode == 200) {
      final map = data['trip'] is Map<String, dynamic>
          ? data['trip'] as Map<String, dynamic>
          : data;
      return Trip.fromJson(map);
    }
    throw Exception(data['message'] ?? 'Failed to load trip (${res.statusCode})');
  }

  Future<Trip> createTrip({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final res = await _client.post(
      _uri(),
      headers: _headers(token: token),
      body: jsonEncode(body),
    );
    final data = _decodeMap(res.body);
    if (res.statusCode == 201 || res.statusCode == 200) {
      final map = data['trip'] is Map<String, dynamic>
          ? data['trip'] as Map<String, dynamic>
          : data;
      return Trip.fromJson(map);
    }
    throw Exception(data['message'] ?? 'Failed to create trip (${res.statusCode})');
  }

  Future<Trip> chooseTrip({
    required String token,
    required String tripId,
  }) async {
    final res = await _client.post(
      _uri('/$tripId/choose'),
      headers: _headers(token: token),
    );
    final data = _decodeMap(res.body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      final map = data['trip'] is Map<String, dynamic>
          ? data['trip'] as Map<String, dynamic>
          : data;
      return Trip.fromJson(map);
    }
    throw Exception(
        data['message'] ?? 'Failed to update chosen trip (${res.statusCode})');
  }

  Future<Trip> updateTripDates({
    required String token,
    required String tripId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final payload = <String, dynamic>{
      if (startDate != null) 'startDate': startDate.toIso8601String(),
      if (endDate != null) 'endDate': endDate.toIso8601String(),
    };

    final res = await _client.put(
      _uri('/$tripId'),
      headers: _headers(token: token),
      body: jsonEncode(payload),
    );
    final data = _decodeMap(res.body);
    if (res.statusCode == 200) {
      final map = data['trip'] is Map<String, dynamic>
          ? data['trip'] as Map<String, dynamic>
          : data;
      return Trip.fromJson(map);
    }
    throw Exception(
        data['message'] ?? 'Failed to update trip dates (${res.statusCode})');
  }

  Future<void> deleteTrip({
    required String token,
    required String tripId,
  }) async {
    final res =
        await _client.delete(_uri('/$tripId'), headers: _headers(token: token));
    if (res.statusCode == 200) return;
    final data = _decodeMap(res.body);
    throw Exception(data['message'] ?? 'Failed to delete trip (${res.statusCode})');
  }

  Map<String, dynamic> _decodeMap(String body) {
    if (body.isEmpty) return {};
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : {};
  }
}