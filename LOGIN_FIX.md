# Fix: "Invalid username or password" Login Error

## 🔴 Problem

You're seeing an error when trying to login with the admin credentials:
- **Username**: `admin`
- **Password**: `admin123`
- **Error message**: "Invalid username or password"

## 🟢 Root Cause

**Firebase Firestore security rules are blocking access to the database.**

By default, Firestore **denies ALL reads and writes**. Without proper security rules configured, the app cannot:
1. Read user data from the `users` collection
2. Read/write password hashes from the `_passwords` collection  
3. Create the default admin account on first run

## ✅ Solution (3 Steps)

### Step 1: Set Up Firestore Security Rules

1. Open Firebase Console: https://console.firebase.google.com
2. Select project: **pwtender-c50d1**
3. Click **Firestore Database** (left sidebar)
4. Click **Rules** tab at the top
5. Replace ALL the existing rules with this code:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Allow public read/write for development
    // WARNING: This is INSECURE for production!
    match /{document=**} {
      allow read, write: if true;
    }
    
  }
}
```

6. Click **Publish** button
7. Wait 1-2 seconds for rules to be published

### Step 2: Close and Restart the App

1. Close the Flutter app completely (press `q` in terminal or close the window)
2. Wait 5 seconds
3. Run the app again:
   ```bash
   flutter run
   ```

### Step 3: Test Login

1. At the login screen, enter:
   - **Username**: `admin`
   - **Password**: `admin123`
2. Click **LOGIN**

✅ **You should now be logged in successfully!**

## 🔍 What's Happening Behind the Scenes

When you first run the app after setting up security rules:

1. **Firebase Initializer** runs and checks if any users exist in Firestore
2. If no users found, it **automatically creates the default admin account**:
   - Username: `admin`
   - Password: `admin123`
   - ID: `seed_admin_001`
3. It stores:
   - User document in `users` collection
   - Password hash in `_passwords` collection
4. When you login, it:
   - Looks up the user by username
   - Compares the password hash
   - Creates a session
   - Redirects to the dashboard

## 🐛 If You Still Have Issues

### Issue: "Invalid username or password" still appears

**Check 1: Verify security rules are published**
- Go to Firebase Console → Firestore → Rules
- Confirm you see the new rules (not the default deny-all)
- Check the timestamp shows rules were updated recently

**Check 2: Clear app data and restart**
```bash
flutter clean
flutter run
```

**Check 3: Run Firebase Diagnostics**

The app now includes a diagnostic tool. To use it, add this to your code temporarily and run:

```dart
import 'package:pw_tender_application/core/utils/firebase_diagnostics.dart';

// In main() after Firebase.initializeApp():
await FirebaseDiagnostics.runDiagnostics();
```

This will check:
- ✅ Firestore connection
- ✅ Read/write permissions
- ✅ Admin user exists
- ✅ Password hash is correct

### Issue: Admin account not being created

If diagnostics show admin user doesn't exist:

```dart
import 'package:pw_tender_application/core/utils/firebase_diagnostics.dart';

// Run this once to manually create admin:
await FirebaseDiagnostics.createAdminManually();
```

Then try login again.

## ⚠️ IMPORTANT FOR PRODUCTION

**DO NOT use the permissive security rules in production!**

Before deploying to production, replace the rules with proper authentication-based access control. See `FIREBASE_SECURITY_RULES.md` for production-ready rules.

## 📚 Related Documentation

- [Complete Firebase Setup Guide](./FIREBASE_CONSOLE_SETUP.md)
- [Firebase Security Rules Guide](./FIREBASE_SECURITY_RULES.md)
- [Firebase Integration Complete](./FIREBASE_INTEGRATION_COMPLETE.txt)

## 🆘 Still Not Working?

If the issue persists after following all steps:

1. Check Firebase Console for any error messages
2. Verify your internet connection
3. Try in a different browser or incognito mode
4. Check Flutter console output for detailed error messages
5. Create a new Firebase project and start over

**Contact**: Check logs in Flutter terminal and share the error message for debugging.
