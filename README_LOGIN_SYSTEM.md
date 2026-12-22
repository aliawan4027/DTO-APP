# PW Tender Application - Login System

## Overview
This Flutter application features a secure login system with separate admin and user dashboards.

## Features Implemented

### 1. **Login Screen**
- Single unified login page for both admin and users
- Logo integration from assets folder
- Form validation
- Loading state during authentication
- Password visibility toggle
- Professional UI with gradient background

### 2. **Admin Dashboard**
- **Username:** admin
- **Password:** admin123
- Create new user accounts
- Delete existing users
- View all registered users
- User management interface
- Logout functionality

### 3. **User Dashboard**
- Access for users created by admin
- Personalized welcome message
- Quick access feature cards (Tenders, Reports, Documents, Settings)
- User information display
- Logout functionality

### 4. **App Icon**
- Custom app icon using logo.png from assets folder
- Applied to Android, iOS, and Windows platforms

## Login Credentials

### Admin Access
- **Username:** admin
- **Password:** admin123
- **Access:** Admin Dashboard (can add/delete users)

### User Access
- Users must be created by the admin
- Each user gets their own username and password
- **Access:** User Dashboard (standard features)

## Project Structure

```
lib/
├── main.dart                      # App entry point
├── models/
│   └── user_model.dart           # User data model
├── screens/
│   ├── login_screen.dart         # Login page
│   ├── admin_dashboard.dart      # Admin dashboard
│   └── user_dashboard.dart       # User dashboard
└── services/
    └── auth_service.dart         # Authentication logic
```

## How to Use

### 1. Run the Application
```bash
flutter run -d windows
```

### 2. Login as Admin
1. Launch the application
2. Enter username: `admin`
3. Enter password: `admin123`
4. Click LOGIN
5. You'll be directed to the Admin Dashboard

### 3. Create Users (Admin Only)
1. In Admin Dashboard, click the "Add User" button
2. Enter a username and password
3. Click "Add User"
4. User will appear in the list

### 4. Delete Users (Admin Only)
1. In Admin Dashboard, click the delete icon next to any user
2. Confirm deletion
3. User will be removed

### 5. Login as Regular User
1. Logout from admin dashboard
2. Enter the username and password created by admin
3. Click LOGIN
4. You'll be directed to the User Dashboard

## Data Storage

Currently, user data is stored **in-memory** (RAM):
- Data persists during app session
- Data is lost when app closes
- Ready for Firebase integration in future stages

## Future Enhancements (Firebase Integration)

The application is structured to easily integrate with Firebase:
- Replace `AuthService` with Firebase Authentication
- Store user data in Cloud Firestore
- Add password reset functionality
- Enable email verification
- Add profile pictures
- Implement role-based access control

## Technical Details

### Dependencies
- **flutter**: Core framework
- **cupertino_icons**: iOS-style icons
- **flutter_launcher_icons**: Custom app icon generation

### Platforms Supported
- ✅ Windows Desktop
- ✅ Android (ready)
- ✅ iOS (ready)

### Authentication Flow
1. User enters credentials
2. System checks if admin credentials
3. If admin: Navigate to Admin Dashboard
4. If not admin: Check against user list
5. If user exists: Navigate to User Dashboard
6. If invalid: Show error message

## Screenshots Description

### Login Screen
- Logo at top
- Username and password fields
- Login button
- Admin credentials hint

### Admin Dashboard
- Welcome header with user count
- List of all users
- Add user button (floating action button)
- Delete user functionality
- Logout option

### User Dashboard
- Personalized welcome card
- Feature cards (Tenders, Reports, Documents, Settings)
- User information section
- Logout option

## Security Notes

⚠️ **Important**: This is a development version
- Passwords are stored in plain text (in-memory only)
- No encryption implemented yet
- No secure storage
- Suitable for development/testing only
- Implement proper security when moving to production

## Migration to Firebase (Planned)

When ready for Firebase:
1. Add Firebase dependencies to `pubspec.yaml`
2. Update `auth_service.dart` to use Firebase Auth
3. Store user data in Firestore
4. Enable Firebase Security Rules
5. Add password hashing
6. Implement email verification

## Support

For issues or questions about this login system:
- Check the code comments
- Review the AuthService class
- Examine the navigation flow in login_screen.dart

## Version
- **Current Version:** 1.0.0
- **Flutter SDK:** 3.11.0+
- **Last Updated:** November 27, 2026
