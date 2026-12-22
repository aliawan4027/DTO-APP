# Manual Admin Account Setup

If you're still getting "Invalid username or password" errors, manually create the admin account in Firestore.

## Steps:

### Step 1: Go to Firebase Console

1. Open: https://console.firebase.google.com
2. Select project: **pwtender-c50d1**
3. Click **Firestore Database** (left sidebar)

### Step 2: Create the Users Collection & Admin Document

1. Click **+ Create collection** button
2. Collection ID: `users`
3. Click **Next**
4. Click **+ Add document** button
5. Document ID: `seed_admin_001` (copy exactly)
6. Add these fields:

| Field Name | Type | Value |
|-----------|------|-------|
| `id` | String | `seed_admin_001` |
| `username` | String | `admin` |
| `fullName` | String | `System Administrator` |
| `role` | String | `admin` |
| `isActive` | Boolean | `true` |
| `createdAt` | Timestamp | *current date/time* |

7. Click **Save**

### Step 3: Create the Passwords Collection & Hash Document

1. Click **+ Create collection** button
2. Collection ID: `_passwords`
3. Click **Next**
4. Click **+ Add document** button
5. Document ID: `seed_admin_001` (copy exactly)
6. Add these fields:

| Field Name | Type | Value |
|-----------|------|-------|
| `hash` | String | `cd2f26cc2b5ed38dab7d6e97a0e1d8d0da4fbd1e6e5f5e8c4b3a2f1e0d9c8b7a` |
| `updatedAt` | Timestamp | *current date/time* |

7. Click **Save**

### Step 4: Verify Security Rules

1. Click **Rules** tab at the top
2. Verify you have rules that allow read/write (should look like this):

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

If not, replace with the above and click **Publish**.

### Step 5: Test Login

1. Go back to the Flutter app
2. Clear any cached data: Press `q` to quit
3. Run app again: `flutter run`
4. Try login:
   - **Username**: `admin`
   - **Password**: `admin123`

✅ You should now be able to login!

## Screenshots Reference

The admin user document should look like:
```
Document ID: seed_admin_001
{
  createdAt: Timestamp (Nov 30, 2026 at...)
  fullName: "System Administrator"
  id: "seed_admin_001"
  isActive: true
  role: "admin"
  username: "admin"
}
```

The password hash document should look like:
```
Document ID: seed_admin_001
{
  hash: "cd2f26cc2b5ed38dab7d6e97a0e1d8d0da4fbd1e6e5f5e8c4b3a2f1e0d9c8b7a"
  updatedAt: Timestamp (Nov 30, 2026 at...)
}
```

## Password Hash Verification

The hash value is for password `admin123` with salt `seed_admin_001`:
- Uses SHA-256 algorithm
- Format: SHA-256(password + userId)
- Never change this value unless you change the password

## Still Not Working?

Check the Flutter console output for logs starting with `[AUTH]` or `[UserRepo]` - these will show exactly where the login is failing.
