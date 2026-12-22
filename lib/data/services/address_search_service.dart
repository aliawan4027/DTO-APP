/// Address suggestion from search service
class AddressSuggestion {
  final String displayName;
  final String street;
  final String suburb;
  final String state;
  final String postcode;
  final double latitude;
  final double longitude;

  const AddressSuggestion({
    required this.displayName,
    required this.street,
    required this.suburb,
    required this.state,
    required this.postcode,
    required this.latitude,
    required this.longitude,
  });
}

/// Abstract service for address search and autocomplete
/// Implementation can be swapped (Nominatim, Google Places, etc.)
abstract class AddressSearchService {
  /// Search for addresses matching the query
  /// Returns list of suggestions (Australia only)
  Future<List<AddressSuggestion>> search(String query);

  /// Cancel any pending requests
  void cancelPendingRequests();
}
