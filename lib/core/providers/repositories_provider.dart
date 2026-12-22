import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/local_auth_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/repositories/firebase_user_repository.dart';
import '../../data/repositories/project_repository.dart';
import '../../data/repositories/firebase_project_repository.dart';
import '../../data/repositories/tenderer_label_repository.dart';
import '../../data/repositories/local_tenderer_label_repository.dart';
import '../../data/services/address_search_service.dart';
import '../../data/services/nominatim_address_service.dart';

/// Auth repository provider
/// Uses LocalAuthRepository with Firebase UserRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return LocalAuthRepository(ref.watch(userRepositoryProvider));
});

/// User repository provider
/// Now uses Firebase implementation for multi-device synchronization
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return FirebaseUserRepository(FirebaseFirestore.instance);
});

/// Project repository provider
/// Now uses Firebase implementation for real-time updates
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return FirebaseProjectRepository(FirebaseFirestore.instance);
});

/// Tenderer labels repository provider
/// Still using local implementation (consider Firebase migration later)
final tendererLabelRepositoryProvider = Provider<TendererLabelRepository>((
  ref,
) {
  return LocalTendererLabelRepository();
});

/// Address search service provider
/// Swap NominatimAddressService with GooglePlacesAddressService here later
/// (requires API key and google_maps_flutter package)
final addressSearchServiceProvider = Provider<AddressSearchService>((ref) {
  return NominatimAddressService();
});
