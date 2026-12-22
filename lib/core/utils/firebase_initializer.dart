import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/app_user.dart';
import '../../data/seed/dev_seed.dart';

/// Initialize Firebase data on first run (only when NOT in local mode)
class FirebaseInitializer {
  static Future<void> initialize() async {
    // Skip Firebase in local mode
    // In production, this would check a provider, but for now we just catch errors gracefully
    final firestore = FirebaseFirestore.instance;

    try {
      // Check if any users exist
      final usersSnapshot = await firestore.collection('users').limit(1).get();

      print(
        '[FirebaseInit] Users collection checked. Document count: ${usersSnapshot.docs.length}',
      );

      if (usersSnapshot.docs.isEmpty) {
        print(
          '[FirebaseInit] No users found. Creating default admin account...',
        );
        // Create default admin account
        await _seedDefaultAdmin(firestore);
      } else {
        print(
          '[FirebaseInit] Existing users found. Admin account not created.',
        );
        // Verify admin user exists
        final adminUser = await firestore
            .collection('users')
            .doc('seed_admin_001')
            .get();
        if (adminUser.exists) {
          print(
            '[FirebaseInit] Admin user (seed_admin_001) verified in Firestore',
          );
        }
      }
    } catch (e) {
      print('[FirebaseInit] ❌ Error initializing Firebase: $e');
      // Try to create admin anyway
      try {
        await _seedDefaultAdmin(firestore);
      } catch (e2) {
        print('[FirebaseInit] Failed to create admin on retry: $e2');
      }
    }
  }

  static Future<void> _seedDefaultAdmin(FirebaseFirestore firestore) async {
    try {
      print('[FirebaseInit] Creating admin user...');

      final admin = AppUser(
        id: DevSeed.defaultAdminId,
        username: DevSeed.defaultAdminUsername,
        fullName: 'System Administrator',
        role: 'admin',
        isActive: true,
        createdAt: DateTime.now(),
      );

      print('[FirebaseInit] Admin user object created: ${admin.username}');

      // Create user document
      print('[FirebaseInit] Writing user document to Firestore...');
      await firestore.collection('users').doc(admin.id).set(admin.toJson());
      print('[FirebaseInit] User document written successfully');

      // Create password hash document
      print('[FirebaseInit] Writing password hash to Firestore...');
      await firestore.collection('_passwords').doc(admin.id).set({
        'hash': DevSeed.getAdminPasswordHash(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('[FirebaseInit] Password hash written successfully');

      print('✅ Default admin account created: ${DevSeed.defaultAdminUsername}');
    } catch (e) {
      print('❌ Error seeding default admin: $e');
      rethrow;
    }
  }

  /// Clear all Firebase data (for testing/reset)
  static Future<void> clearAllData() async {
    final firestore = FirebaseFirestore.instance;

    try {
      print('🗑️ Clearing all Firebase data...');

      final batch = firestore.batch();

      // List of collections to clear
      final collections = [
        'users',
        'projects',
        'activity_logs',
        '_passwords',
        '_counters',
      ];

      for (final collection in collections) {
        final docs = await firestore.collection(collection).get();
        for (final doc in docs.docs) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();
      print('✅ All data cleared');
    } catch (e) {
      print('❌ Error clearing data: $e');
      rethrow;
    }
  }

  /// Manually create admin account (for troubleshooting)
  static Future<void> ensureAdminExists() async {
    final firestore = FirebaseFirestore.instance;

    try {
      final adminExists = await firestore
          .collection('users')
          .doc('seed_admin_001')
          .get();

      if (!adminExists.exists) {
        print('[FirebaseInit] Admin not found, creating...');
        await _seedDefaultAdmin(firestore);
      } else {
        print('[FirebaseInit] Admin already exists');
      }
    } catch (e) {
      print('[FirebaseInit] Error ensuring admin exists: $e');
    }
  }
}
