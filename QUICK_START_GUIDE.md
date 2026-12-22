# Quick Start Guide - PW Tender Application

## ✅ What's Been Implemented

### 1. **Login System**
- ✅ Single login page for admin and users
- ✅ Logo from assets folder integrated
- ✅ Form validation
- ✅ Password visibility toggle

### 2. **Admin Features** 
- ✅ Admin credentials: username `admin` / password `admin123`
- ✅ Create new user accounts
- ✅ Delete user accounts
- ✅ View all users
- ✅ Admin dashboard

### 3. **User Features**
- ✅ User login with admin-created credentials
- ✅ User dashboard with feature cards
- ✅ Logout functionality

### 4. **App Icon**
- ✅ Custom icon using logo.png
- ✅ Applied to Windows, Android, and iOS

## 🚀 How to Run

### Option 1: Run on Windows Desktop
```bash
cd c:\Users\New\Desktop\PW_Tender_Application\pw_tender_application
flutter run -d windows
```

### Option 2: Run on Android Emulator
```bash
flutter run -d emulator
```

### Option 3: Choose Device
```bash
flutter run
# Then select from available devices
```

## 📋 Testing the Application

### Test 1: Admin Login
1. Launch the app
2. Enter username: `admin`
3. Enter password: `admin123`
4. Click LOGIN
5. ✅ You should see the Admin Dashboard

### Test 2: Create a User
1. In Admin Dashboard, click "+ ADD USER" button
2. Enter username: `testuser`
3. Enter password: `test123`
4. Click "Add User"
5. ✅ User should appear in the list

### Test 3: User Login
1. Click logout icon (top right)
2. Enter username: `testuser`
3. Enter password: `test123`
4. Click LOGIN
5. ✅ You should see the User Dashboard

### Test 4: Delete a User
1. Login as admin
2. Find the user in the list
3. Click the delete icon (red trash icon)
4. Confirm deletion
5. ✅ User should be removed from the list

## 📁 Project Structure

```
lib/
├── main.dart                           # App entry point
├── models/
│   └── user_model.dart                # User data model
├── screens/
│   ├── login_screen.dart              # Login page
│   ├── admin_dashboard.dart           # Admin interface
│   └── user_dashboard.dart            # User interface
└── services/
    └── auth_service.dart              # Authentication logic

assets/
├── logo.png                           # Company logo (used in app)
└── Construction.jpg                   # Background image
```

## 🔑 Default Credentials

| Role  | Username | Password   | Access                    |
|-------|----------|------------|---------------------------|
| Admin | admin    | admin123   | Full admin dashboard      |
| User  | (varies) | (varies)   | Standard user dashboard   |

> **Note:** Admin creates all user accounts. There's no self-registration.

## 🎨 Features by Screen

### Login Screen
- Logo display
- Username field
- Password field (with show/hide toggle)
- Login button
- Loading indicator during login
- Error messages for invalid credentials

### Admin Dashboard
- Welcome header with admin icon
- Total users count
- User list with:
  - Username
  - Creation date
  - Delete button
- Floating "Add User" button
- Logout option

### User Dashboard
- Personalized welcome card
- Feature cards:
  - 📄 Tenders
  - 📊 Reports
  - 📁 Documents
  - ⚙️ Settings
- User information display
- Logout option

## 💾 Data Storage (Current)

**In-Memory Storage:**
- User data stored in RAM
- Data persists during app session
- Data lost when app closes
- Perfect for development/testing

**Future (Firebase):**
- Persistent cloud storage
- Real-time synchronization
- Secure authentication
- Password recovery

## 🛠️ Build Commands

### Run in Debug Mode
```bash
flutter run
```

### Build for Windows
```bash
flutter build windows
```

### Build for Android
```bash
flutter build apk
```

### Build for iOS
```bash
flutter build ios
```

## 📱 App Icon Generation

The app icon has been generated from `assets/logo.png`:
```bash
flutter pub run flutter_launcher_icons
```

To regenerate icons after changing logo.png:
```bash
flutter clean
flutter pub get
flutter pub run flutter_launcher_icons
```

## ⚠️ Important Notes

1. **Data Persistence:** Currently data is in-memory only. Close the app = lose all users.

2. **Admin Password:** Cannot be changed in current version (hardcoded as `admin123`).

3. **Security:** This is a development version. Passwords are not encrypted.

4. **Firebase Ready:** Code structure is ready for Firebase integration.

5. **No Password Recovery:** Since there's no backend yet, lost passwords require admin to recreate the user.

## 🐛 Troubleshooting

### App won't run
```bash
flutter clean
flutter pub get
flutter run
```

### Assets not loading
Check `pubspec.yaml` has:
```yaml
flutter:
  assets:
    - assets/logo.png
    - assets/Construction.jpg
```

### Icon not updated
```bash
flutter clean
flutter pub get
flutter pub run flutter_launcher_icons
flutter run
```

### "Invalid credentials" on login
- For admin: Use exactly `admin` and `admin123`
- For users: Ensure the user was created by admin
- Usernames and passwords are case-sensitive

## 🎯 Next Steps (Future Development)

1. **Firebase Integration**
   - Replace in-memory storage
   - Add Firebase Authentication
   - Store users in Firestore

2. **Additional Features**
   - Password reset functionality
   - Email verification
   - Profile management
   - Role-based permissions
   - Activity logging

3. **Enhanced Security**
   - Password hashing
   - Secure storage
   - Session management
   - Two-factor authentication

4. **Business Features**
   - Tender management
   - Document upload
   - Report generation
   - Notifications

## 📞 Need Help?

- Check the README_LOGIN_SYSTEM.md for detailed documentation
- Review the code comments in auth_service.dart
- Test the application following the test cases above

---

**Version:** 1.0.0  
**Last Updated:** November 27, 2026  
**Platform:** Windows Desktop (Primary)
