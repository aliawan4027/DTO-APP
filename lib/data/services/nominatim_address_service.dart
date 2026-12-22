import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'address_search_service.dart';

/// Implementation of AddressSearchService using OpenStreetMap Nominatim API
/// Free service with rate limiting (max 1 request per second)
///
/// To swap to Google Places API later:
/// 1. Create GooglePlacesAddressService implementing AddressSearchService
/// 2. Add google_maps_flutter and google_place packages to pubspec.yaml
/// 3. Add API key to environment variables
/// 4. Update the provider in repositories_provider.dart
class NominatimAddressService implements AddressSearchService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';
  static const String _userAgent = 'PreciseWayTenderApp/1.0';
  static const int _minQueryLength = 3;
  static const Duration _rateLimitDelay = Duration(
    milliseconds: 1100,
  ); // 1 req/sec

  DateTime? _lastRequestTime;
  final Map<String, List<AddressSuggestion>> _cache = {};
  http.Client? _client;

  @override
  Future<List<AddressSuggestion>> search(String query) async {
    final trimmedQuery = query.trim();

    // Validation
    if (trimmedQuery.length < _minQueryLength) {
      return [];
    }

    // Check cache
    if (_cache.containsKey(trimmedQuery)) {
      return _cache[trimmedQuery]!;
    }

    // Rate limiting: ensure at least 1 second between requests
    if (_lastRequestTime != null) {
      final timeSinceLastRequest = DateTime.now().difference(_lastRequestTime!);
      if (timeSinceLastRequest < _rateLimitDelay) {
        await Future.delayed(_rateLimitDelay - timeSinceLastRequest);
      }
    }

    try {
      _client = http.Client();
      _lastRequestTime = DateTime.now();

      // Build request URL
      final uri = Uri.parse('$_baseUrl/search').replace(
        queryParameters: {
          'format': 'jsonv2',
          'addressdetails': '1',
          'countrycodes': 'au',
          'limit': '6',
          'q': trimmedQuery,
        },
      );

      final response = await _client!
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        throw Exception('Address search failed: ${response.statusCode}');
      }

      final List<dynamic> results = json.decode(response.body);
      final suggestions = results
          .map((result) => _parseSuggestion(result))
          .whereType<AddressSuggestion>()
          .toList();

      // Cache results
      _cache[trimmedQuery] = suggestions;

      return suggestions;
    } catch (e) {
      // On error, return empty list (allow manual entry)
      return [];
    } finally {
      _client?.close();
      _client = null;
    }
  }

  AddressSuggestion? _parseSuggestion(Map<String, dynamic> result) {
    try {
      final address = result['address'] as Map<String, dynamic>?;
      if (address == null) return null;

      // Extract address components
      final street = _buildStreetAddress(address);
      final suburb =
          address['suburb'] as String? ??
          address['city'] as String? ??
          address['town'] as String? ??
          '';
      final state = _parseState(address['state'] as String?);
      final postcode = address['postcode'] as String? ?? '';

      if (street.isEmpty || suburb.isEmpty || state.isEmpty) {
        return null;
      }

      final displayName = result['display_name'] as String;
      final lat = double.parse(result['lat'].toString());
      final lon = double.parse(result['lon'].toString());

      return AddressSuggestion(
        displayName: displayName,
        street: street,
        suburb: suburb,
        state: state,
        postcode: postcode,
        latitude: lat,
        longitude: lon,
      );
    } catch (e) {
      return null;
    }
  }

  String _buildStreetAddress(Map<String, dynamic> address) {
    final parts = <String>[];

    if (address['house_number'] != null) {
      parts.add(address['house_number'] as String);
    }

    final road =
        address['road'] as String? ??
        address['street'] as String? ??
        address['pedestrian'] as String?;

    if (road != null) {
      parts.add(road);
    }

    return parts.join(' ');
  }

  String _parseState(String? state) {
    if (state == null) return '';

    final stateLower = state.toLowerCase();

    // Map full names to abbreviations
    if (stateLower.contains('new south wales')) return 'NSW';
    if (stateLower.contains('victoria')) return 'VIC';
    if (stateLower.contains('queensland')) return 'QLD';
    if (stateLower.contains('south australia')) return 'SA';
    if (stateLower.contains('western australia')) return 'WA';
    if (stateLower.contains('tasmania')) return 'TAS';
    if (stateLower.contains('northern territory')) return 'NT';
    if (stateLower.contains('australian capital territory')) return 'ACT';

    // Already abbreviated
    final stateUpper = state.toUpperCase();
    if ([
      'NSW',
      'VIC',
      'QLD',
      'SA',
      'WA',
      'TAS',
      'NT',
      'ACT',
    ].contains(stateUpper)) {
      return stateUpper;
    }

    return '';
  }

  @override
  void cancelPendingRequests() {
    _client?.close();
    _client = null;
  }

  /// Clear cache (useful for testing)
  void clearCache() {
    _cache.clear();
  }
}
