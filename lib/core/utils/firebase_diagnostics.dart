import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Firebase diagnostics tool for troubleshooting setup issues
class FirebaseDiagnostics {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Run all diagnostics and return results
  static Future<Map<String, dynamic>> runDiagnostics() async {
    print('\n🔍 Running Firebase Diagnostics...\n');

    final results = <String, dynamic>{};

    // Test 1: Can we connect to Firestore?
    results['firestore_connection'] = await _testConnection();

    // Test 2: Can we read from users collection?
    results['users_read'] = await _testUsersRead();

    // Test 3: Can we write to users collection?
    results['users_write'] = await _testUsersWrite();

    // Test 4: Check if admin user exists
    results['admin_user_exists'] = await _checkAdminUser();

    // Test 5: Check if password hash exists for admin
    results['admin_password_hash_exists'] = await _checkAdminPasswordHash();

    // Test 6: Verify admin password hash is correct
    results['admin_password_hash_valid'] = await _verifyAdminPasswordHash();

    // Print summary
    _printSummary(results);

    return results;
  }

  static Future<bool> _testConnection() async {
    print('1️⃣  Testing Firestore connection...');
    try {
      final doc = await _firestore.collection('users').limit(1).get();
      print('   ✅ Connection successful');
      print('   📊 Users collection has ${doc.docs.length} document(s)\n');
      return true;
    } catch (e) {
      print('   ❌ Connection failed: $e\n');
      return false;
    }
  }

  static Future<bool> _testUsersRead() async {
    print('2️⃣  Testing read from users collection...');
    try {
      await _firestore.collection('users').get();
      print('   ✅ Read successful\n');
      return true;
    } catch (e) {
      print('   ❌ Read failed: $e');
      print('   💡 Likely cause: Security rules deny read access\n');
      return false;
    }
  }

  static Future<bool> _testUsersWrite() async {
    print('3️⃣  Testing write to users collection...');
    try {
      final testDocId =
          'diagnostic_test_${DateTime.now().millisecondsSinceEpoch}';
      await _firestore.collection('users').doc(testDocId).set({
        'test': true,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Clean up
      await _firestore.collection('users').doc(testDocId).delete();

      print('   ✅ Write successful\n');
      return true;
    } catch (e) {
      print('   ❌ Write failed: $e');
      print('   💡 Likely cause: Security rules deny write access\n');
      return false;
    }
  }

  static Future<bool> _checkAdminUser() async {
    print('4️⃣  Checking if admin user exists...');
    try {
      final doc = await _firestore
          .collection('users')
          .doc('seed_admin_001')
          .get();

      if (doc.exists) {
        print('   ✅ Admin user found (seed_admin_001)');
        print('   📄 Admin data: ${doc.data()}\n');
        return true;
      } else {
        print('   ⚠️  Admin user NOT found');
        print('   💡 Admin may not have been created on first run\n');
        return false;
      }
    } catch (e) {
      print('   ❌ Error checking admin user: $e\n');
      return false;
    }
  }

  static Future<bool> _checkAdminPasswordHash() async {
    print('5️⃣  Checking if admin password hash exists...');
    try {
      final doc = await _firestore
          .collection('_passwords')
          .doc('seed_admin_001')
          .get();

      if (doc.exists) {
        print('   ✅ Password hash found');
        print('   🔐 Hash: ${doc.data()?['hash']}\n');
        return true;
      } else {
        print('   ⚠️  Password hash NOT found');
        print('   💡 Admin password may not have been created\n');
        return false;
      }
    } catch (e) {
      print('   ❌ Error checking password hash: $e\n');
      return false;
    }
  }

  static Future<bool> _verifyAdminPasswordHash() async {
    print('6️⃣  Verifying admin password hash...');
    try {
      const password = 'admin123';
      const userId = 'seed_admin_001';

      // Calculate expected hash
      final bytes = utf8.encode(password + userId);
      final expectedHash = sha256.convert(bytes).toString();

      print('   📋 Expected hash: $expectedHash');

      // Get actual hash from Firestore
      final doc = await _firestore.collection('_passwords').doc(userId).get();

      if (!doc.exists) {
        print('   ⚠️  No password hash in Firestore\n');
        return false;
      }

      final actualHash = doc.data()?['hash'] as String?;
      print('   📋 Actual hash:   $actualHash');

      if (actualHash == expectedHash) {
        print('   ✅ Password hash is CORRECT\n');
        return true;
      } else {
        print('   ❌ Password hash MISMATCH');
        print('   💡 Admin password may be incorrect\n');
        return false;
      }
    } catch (e) {
      print('   ❌ Error verifying password hash: $e\n');
      return false;
    }
  }

  static void _printSummary(Map<String, dynamic> results) {
    print('\n' + ('=' * 60));
    print('DIAGNOSTIC SUMMARY');
    print('=' * 60);

    int passed = 0;
    int failed = 0;

    results.forEach((test, result) {
      final status = result ? '✅ PASS' : '❌ FAIL';
      print('$status - $test');
      result ? passed++ : failed++;
    });

    print('=' * 60);
    print('$passed passed, $failed failed');
    print('=' * 60 + '\n');

    if (failed > 0) {
      print('⚠️  ISSUES DETECTED');
      print('See FIREBASE_SECURITY_RULES.md for setup instructions\n');
    } else {
      print('✅ All checks passed! Firebase is properly configured.\n');
    }
  }

  /// Create admin user manually if diagnostics show it doesn't exist
  static Future<void> createAdminManually() async {
    print('\n🔧 Creating admin user manually...\n');

    try {
      const adminId = 'seed_admin_001';
      const username = 'admin';
      const password = 'admin123';

      // Calculate password hash
      final bytes = utf8.encode(password + adminId);
      final hash = sha256.convert(bytes).toString();

      // Create batch write
      final batch = _firestore.batch();

      // Create user document
      final userRef = _firestore.collection('users').doc(adminId);
      batch.set(userRef, {
        'id': adminId,
        'username': username,
        'fullName': 'System Administrator',
        'role': 'admin',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create password hash document
      final passRef = _firestore.collection('_passwords').doc(adminId);
      batch.set(passRef, {
        'hash': hash,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      print('✅ Admin user created successfully!');
      print('   Username: $username');
      print('   Password: $password\n');
    } catch (e) {
      print('❌ Failed to create admin user: $e');
      print('   Make sure Firestore security rules allow writes\n');
    }
  }
}
