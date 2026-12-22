# Firebase Console Setup Checklist

## ✅ Pre-Setup
- [x] Project created: `pwtender` (ID: `pwtender-c50d1`)
- [x] Firebase dependencies added
- [x] Firebase initialized in app
- [x] Flutter app updated with Firebase configuration

---

## 🔧 Console Configuration (DO THIS NEXT)

### 1. Enable Firestore Database
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select project `pwtender-c50d1`
3. Click **Firestore Database** (left sidebar)
4. Click **Create Database**
5. Choose region (closest to your location is best)
6. Start in **Test Mode** (permissive rules for now)
7. Click **Create**

**Result:** You should see empty Firestore database

---

### 2. Create Firestore Composite Indexes

Go to **Firestore Database** → **Indexes** tab

**Create these indexes:**

#### Index 1: Users Collection
| Field | Type | Order |
|-------|------|-------|
| username | String | Ascending |

**Command to create:**
```
Collection: users
Fields: username (Ascending)
```

#### Index 2: Projects by Status & Date
| Field | Type | Order |
|-------|------|-------|
| status | String | Ascending |
| updatedAt | Timestamp | Descending |

**Command to create:**
```
Collection: projects
Fields: 
  - status (Ascending)
  - updatedAt (Descending)
```

#### Index 3: Activity Logs by User & Time
| Field | Type | Order |
|-------|------|-------|
| userId | String | Ascending |
| timestamp | Timestamp | Descending |

**Command to create:**
```
Collection: activity_logs
Fields:
  - userId (Ascending)
  - timestamp (Descending)
```

#### Index 4: Activity Logs by Project & Time
| Field | Type | Order |
|-------|------|-------|
| projectKey | String | Ascending |
| timestamp | Timestamp | Descending |

**Command to create:**
```
Collection: activity_logs
Fields:
  - projectKey (Ascending)
  - timestamp (Descending)
```

#### Index 5: Projects by Date (For Pagination)
| Field | Type | Order |
|-------|------|-------|
| updatedAt | Timestamp | Descending |

**Command to create:**
```
Collection: projects
Fields: updatedAt (Descending)
```

**Wait for indexes to build** (may take a few minutes)

---

### 3. Configure Firestore Security Rules

1. Go to **Firestore Database** → **Rules** tab
2. Replace existing rules with:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Allow all authenticated operations (development)
    // ⚠️ IMPORTANT: Restrict this for production!
    match /{document=**} {
      allow read, write: if true;
    }
    
    // Optional: Specific rules for security
    match /users/{userId} {
      allow read: if true;
      allow write: if true;
    }
    
    match /_passwords/{userId} {
      allow read: if true;
      allow write: if true;
    }
    
    match /projects/{projectId} {
      allow read, write: if true;
    }
    
    match /activity_logs/{logId} {
      allow read: if true;
      allow write: if true;
    }
  }
}
```

3. Click **Publish**

**Warning:** These are permissive rules for development. Before production, implement proper authentication.

---

### 4. Run the Flutter App

```bash
cd pw_tender_application
flutter pub get
flutter run
```

**What happens on first run:**
1. ✅ Firebase initializes
2. ✅ Checks for existing users
3. ✅ Creates default admin account:
   - Username: `admin`
   - Password: `Admin@123`
4. ✅ All collections created automatically

**Check Firebase Console:**
1. Go to **Firestore Database** → **Data** tab
2. You should see:
   - `users/` collection with 1 document (admin)
   - `_passwords/` collection with 1 document (admin password hash)

---

### 5. Test the App

#### Test 1: Create a Project
1. Login with admin/Admin@123
2. Create a new project
3. Check **Firestore Console** → `projects` collection
4. New document should appear immediately

#### Test 2: Create a User
1. Go to Admin Dashboard
2. Create a new user
3. Check **Firestore Console** → `users` collection
4. New user document should appear

#### Test 3: Activity Logging
1. Perform any action (create/edit project/user)
2. Check **Firestore Console** → `activity_logs` collection
3. New activity entry should appear

#### Test 4: Real-Time Sync (Multi-Device)
1. Open app on **Device A**
2. Open app on **Device B** (another computer)
3. Create a project on **Device A**
4. Watch **Device B** - project appears instantly
5. No app restart needed!

---

## 🔍 Monitoring & Debugging

### Check Firestore Data

1. Go to **Firestore Database** → **Data** tab
2. Browse collections:
   - `users` - User accounts
   - `_passwords` - Password hashes
   - `projects` - Tender projects
   - `activity_logs` - Audit trail

### Monitor Read/Write Operations

1. Go to **Firestore Database** → **Usage** tab
2. See real-time read/write counts
3. Under 50K reads/month = covered by free tier

### View Firestore Logs

1. Go to **Cloud Logging**
2. Filter by `resource.type="cloud_firestore"`
3. See all database operations with timestamps

### Debug Connection Issues

1. Go to **Firebase** → **Realtime Database** (if enabled)
2. Check connection status
3. See active users and data operations

---

## 📊 Firestore Data Structure

After setup, you should see this structure:

```
Firestore Root
├── users/
│   └── {userId}
│       ├── username: "admin"
│       ├── fullName: "System Administrator"
│       ├── role: "admin"
│       ├── isActive: true
│       └── createdAt: timestamp
│
├── _passwords/
│   └── {userId}
│       ├── hash: "sha256hash..."
│       └── updatedAt: timestamp
│
├── projects/
│   └── (empty initially - fill as you create projects)
│
├── activity_logs/
│   └── (initially empty - fills with app activity)
│
└── _counters/
    └── project_id_counter
        └── year_26: 1 (auto-increments)
```

---

## ⚠️ Important Security Notes

### For Development ✅
- Permissive security rules (allow everything)
- Good for testing and development
- Fast iteration

### Before Going Live ❌
- **Change Security Rules** to restrictive mode
- **Enable Firebase Authentication** (optional)
- **Encrypt sensitive data** (passwords already encrypted)
- **Implement role-based access control**
- **Enable audit logging** (already done)
- **Set up backups** and test recovery

---

## 🆘 Troubleshooting Setup

### Error: "Project doesn't exist"
- [ ] Verify project ID: `pwtender-c50d1`
- [ ] Check Firebase Console URL has correct project ID
- [ ] Ensure Firebase is initialized in app

### Error: "Firestore is not enabled"
- [ ] Go to Firestore Database tab
- [ ] Click "Create Database"
- [ ] Select region and start in Test Mode

### Error: "Missing composite index"
- [ ] Go to Firestore Database → Indexes
- [ ] Create missing index (error message shows which one)
- [ ] Wait for index to build

### App doesn't create admin on first run
- [ ] Check Flutter console for errors
- [ ] Verify Firebase connection in app logs
- [ ] Check Firestore Security Rules allow writes
- [ ] Manually create admin in Firebase Console:
  1. Go to Firestore → Data → Create new collection "users"
  2. Add document with ID `seed_admin_001`
  3. Add fields matching AppUser structure

### Real-time updates not working
- [ ] Verify Firestore database is running
- [ ] Check Security Rules allow reads
- [ ] Ensure app is online
- [ ] Check StreamProvider listeners are active
- [ ] Try restarting the app

---

## 📱 Multi-Device Sync Testing

### Setup
1. Run app on **Computer A**
2. Run app on **Computer B** (or emulator)
3. Both logged in as admin

### Test 1: Create Project
1. Create project on Computer A
2. Watch Computer B
3. Project appears instantly
4. ✅ Real-time sync working

### Test 2: Edit Project
1. Edit project on Computer A
2. Watch Computer B refresh automatically
3. Changes visible immediately
4. ✅ Updates syncing

### Test 3: Activity Log
1. Any change on Computer A
2. Activity logged instantly
3. Computer B sees new log entry
4. ✅ Audit trail syncing

### Test 4: Offline
1. Turn off internet on Computer A
2. Create new project (queued locally)
3. Turn internet back on
4. Project uploads to Firebase
5. Computer B sees new project
6. ✅ Offline support working

---

## 🎯 Next Steps After Setup

1. **Test thoroughly** on multiple devices
2. **Monitor Firebase usage** in Console
3. **Plan security rules** for production
4. **Consider Firebase Auth** migration
5. **Set up automated backups**
6. **Plan data migration** for future features (comments, files)

---

## 📞 Quick Reference Links

- [Firebase Console](https://console.firebase.google.com/u/0/project/pwtender-c50d1/)
- [Firestore Database](https://console.firebase.google.com/u/0/project/pwtender-c50d1/firestore/data)
- [Firestore Indexes](https://console.firebase.google.com/u/0/project/pwtender-c50d1/firestore/indexes)
- [Security Rules](https://console.firebase.google.com/u/0/project/pwtender-c50d1/firestore/rules)
- [Firebase Documentation](https://firebase.google.com/docs)

---

## ✅ Completion Checklist

- [ ] Firestore Database created and enabled
- [ ] All 5 composite indexes created
- [ ] Security Rules updated
- [ ] Flutter app runs without errors
- [ ] Default admin account created
- [ ] Can create projects and users
- [ ] Activity logs being recorded
- [ ] Real-time sync tested (multi-device)
- [ ] Data visible in Firestore Console
- [ ] No Firebase errors in app console

**Once all checked:** You're ready for production setup!

---

**Setup Date:** November 30, 2026
**Firebase Project:** pwtender-c50d1
**Status:** Ready for Console Configuration
