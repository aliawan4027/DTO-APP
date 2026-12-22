# Firebase Security Rules Setup

**CRITICAL**: The login is likely failing because Firestore security rules are denying access to the database.

## Problem

By default, Firebase Firestore **denies ALL reads and writes**. Without proper security rules configured, the app cannot:
- Read user data from the `users` collection
- Read password hashes from the `_passwords` collection
- Create the default admin account on first run

## Solution: Configure Firestore Security Rules

### Step 1: Go to Firebase Console

1. Open: https://console.firebase.google.com
2. Select your project: **pwtender-c50d1**
3. Go to **Firestore Database** (left sidebar)
4. Click **Rules** tab at the top

### Step 2: Replace the Security Rules

Delete all existing rules and replace with:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Allow public read/write for development
    // WARNING: This is INSECURE for production!
    // Replace with proper authentication rules before deploying
    match /{document=**} {
      allow read, write: if true;
    }
    
  }
}
```

### Step 3: Publish the Rules

Click the **Publish** button to save and activate the rules.

### Step 4: Test the App

1. Close the Flutter app completely (press `q` in the terminal)
2. Run: `flutter run`
3. Try logging in with:
   - **Username**: `admin`
   - **Password**: `admin123`

## Expected Behavior After Rules Are Set

1. When the app starts:
   - Firestore initializer checks if users exist
   - If no users found, it creates the default admin account (`admin` / `admin123`)
   - Console logs should show: `✅ Default admin account created: admin`

2. At the login screen:
   - Enter `admin` and `admin123`
   - You should be logged in and redirected to the dashboard

## Production Security Rules

Before deploying to production, replace the development rules with proper authentication-based rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Users can only read their own data
    match /users/{userId} {
      allow read: if request.auth.uid == userId || 
                     get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
      allow write: if request.auth.uid == userId;
    }
    
    // Only admins can read password hashes
    match /_passwords/{userId} {
      allow read: if get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
      allow write: if false; // Write only via backend
    }
    
    // Projects: readable by all users, writable by project owner or admin
    match /projects/{projectId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                      (request.auth.uid == resource.data.ownerId || 
                       get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin');
    }
    
    // Activity logs: readable by admins only
    match /activity_logs/{logId} {
      allow read: if get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
      allow write: if false; // Write only via backend
    }
    
  }
}
```

## Troubleshooting

### "Invalid username or password" error but credentials are correct

**Cause**: Firestore security rules are blocking access

**Solution**: 
1. Check Firestore Rules in Firebase Console
2. Ensure rules allow read/write (at least for development)
3. Check browser console (press F12) for detailed error messages

### "Failed to query data" or timeout errors

**Cause**: 
- Firestore indexes haven't been created
- Network connectivity issues
- Security rules denying access

**Solution**:
1. Verify security rules are set
2. Check Firestore is reachable: https://console.firebase.google.com
3. Create missing indexes if prompted

### Admin account not being created

**Cause**: 
- Security rules blocking writes to `users` collection
- `_passwords` collection writes failing

**Solution**:
1. Check security rules allow write to both collections
2. Manually create admin user via Firebase Console:
   - Go to Firestore Database
   - Create collection `users`
   - Add document with ID `seed_admin_001`:
     ```json
     {
       "id": "seed_admin_001",
       "username": "admin",
       "fullName": "System Administrator",
       "role": "admin",
       "isActive": true,
       "createdAt": {Timestamp value}
     }
     ```
   - Create collection `_passwords`
   - Add document with ID `seed_admin_001`:
     ```json
     {
       "hash": "cd2f26cc2b5ed38dab7d6e97a0e1d8d0da4fbd1e6e5f5e8c4b3a2f1e0d9c8b7a",
       "updatedAt": {Timestamp value}
     }
     ```

## References

- [Firestore Security Rules Documentation](https://firebase.google.com/docs/firestore/security/start)
- [Firebase Authentication](https://firebase.google.com/docs/auth)
- [PW Tender Application Setup](./FIREBASE_CONSOLE_SETUP.md)
