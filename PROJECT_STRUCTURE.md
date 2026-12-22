# Project Structure - PW Tender Application

## 📁 Complete Directory Structure

```
pw_tender_application/
│
├── 📱 android/                          # Android platform files
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── res/                    # App icons generated here
│   │   │   └── AndroidManifest.xml
│   │   └── build.gradle.kts
│   └── ...
│
├── 🍎 ios/                              # iOS platform files
│   ├── Runner/
│   │   ├── Assets.xcassets/            # App icons generated here
│   │   └── Info.plist
│   └── ...
│
├── 🪟 windows/                          # Windows platform files
│   ├── runner/
│   │   ├── resources/                  # App icons generated here
│   │   └── main.cpp
│   └── ...
│
├── 🎨 assets/                           # Application assets
│   ├── logo.png                        # ⭐ Company logo (used throughout app)
│   └── Construction.jpg                # Background image
│
├── 📂 lib/                              # Main source code directory
│   │
│   ├── 📄 main.dart                    # ⭐ App entry point
│   │   └── PWTenderApp widget
│   │
│   ├── 📂 models/                      # Data models
│   │   └── user_model.dart            # ⭐ User data structure
│   │       ├── User class
│   │       ├── toMap()
│   │       └── fromMap()
│   │
│   ├── 📂 services/                    # Business logic
│   │   └── auth_service.dart          # ⭐ Authentication service
│   │       ├── Admin credentials
│   │       ├── login()
│   │       ├── logout()
│   │       ├── addUser()
│   │       └── deleteUser()
│   │
│   └── 📂 screens/                     # UI screens
│       ├── login_screen.dart          # ⭐ Login page
│       │   ├── Username input
│       │   ├── Password input
│       │   ├── Login button
│       │   └── Logo display
│       │
│       ├── admin_dashboard.dart       # ⭐ Admin interface
│       │   ├── User list
│       │   ├── Add user dialog
│       │   ├── Delete user function
│       │   └── Logout button
│       │
│       └── user_dashboard.dart        # ⭐ User interface
│           ├── Welcome card
│           ├── Feature cards
│           ├── User info
│           └── Logout button
│
├── 🧪 test/                            # Test files
│   └── widget_test.dart               # Widget tests
│
├── 📋 pubspec.yaml                     # ⭐ Dependencies & assets config
├── 📖 README.md                        # Original Flutter README
├── 📘 README_LOGIN_SYSTEM.md          # ⭐ Login system documentation
├── 📗 QUICK_START_GUIDE.md            # ⭐ Quick reference guide
├── 📙 IMPLEMENTATION_SUMMARY.md       # ⭐ Implementation details
└── 📕 PROJECT_STRUCTURE.md            # ⭐ This file

⭐ = New or modified files
```

## 🔍 Detailed File Descriptions

### Core Application Files

#### `lib/main.dart`
**Purpose:** Application entry point  
**Key Components:**
- `main()` - Initializes the app
- `PWTenderApp` - Root widget with MaterialApp configuration
- Routes to `LoginScreen` as home

**Dependencies:**
```dart
import 'screens/login_screen.dart';
```

---

#### `lib/models/user_model.dart`
**Purpose:** User data structure  
**Key Components:**
- `User` class with properties:
  - `username` (String)
  - `password` (String)
  - `isAdmin` (bool)
  - `createdAt` (DateTime)
- `toMap()` - Convert user to Map
- `fromMap()` - Create user from Map

**Use Case:** Stores user information for authentication and display

---

#### `lib/services/auth_service.dart`
**Purpose:** Authentication and user management  
**Key Components:**
- Singleton pattern for global access
- Admin credentials: `admin` / `admin123`
- User list storage (in-memory)
- Methods:
  - `login()` - Authenticate users
  - `logout()` - Clear current session
  - `addUser()` - Create new user (admin only)
  - `deleteUser()` - Remove user (admin only)
  - `isAdmin()` - Check admin status

**Data Flow:**
```
LoginScreen → AuthService.login() → Dashboard
AdminDashboard → AuthService.addUser() → Update UI
AdminDashboard → AuthService.deleteUser() → Update UI
```

---

### Screen Files

#### `lib/screens/login_screen.dart`
**Purpose:** User authentication interface  

**UI Components:**
- Logo display (from assets)
- Username TextField
- Password TextField (with visibility toggle)
- Login button (with loading state)
- Admin credentials hint

**Navigation:**
```
Admin login → AdminDashboard
User login → UserDashboard
Invalid → SnackBar error
```

**Form Validation:**
- Username required
- Password required
- Shows error messages

---

#### `lib/screens/admin_dashboard.dart`
**Purpose:** Admin user management interface  

**Features:**
1. **Header Section:**
   - Admin icon
   - Welcome message
   - Total users count

2. **User List:**
   - User avatar
   - Username
   - Creation timestamp
   - Delete button

3. **Add User Dialog:**
   - Username input
   - Password input
   - Validation
   - Create button

4. **Actions:**
   - Floating action button for adding users
   - Delete user with confirmation
   - Logout button

**Access:** Only accessible with admin credentials

---

#### `lib/screens/user_dashboard.dart`
**Purpose:** Regular user interface  

**UI Sections:**
1. **Welcome Card:**
   - User avatar
   - Personalized greeting
   - Access level message

2. **Feature Cards Grid:**
   - 📄 Tenders
   - 📊 Reports
   - 📁 Documents
   - ⚙️ Settings
   - (Currently show "coming soon" message)

3. **Information Card:**
   - Username
   - Account type
   - Status

**Access:** Only accessible with valid user credentials

---

### Configuration Files

#### `pubspec.yaml`
**Purpose:** Project configuration and dependencies  

**Key Sections:**
```yaml
dependencies:
  flutter: sdk
  cupertino_icons: ^1.0.8

dev_dependencies:
  flutter_lints: ^6.0.0
  flutter_launcher_icons: ^0.13.1

flutter:
  assets:
    - assets/logo.png
    - assets/Construction.jpg

flutter_launcher_icons:
  android: true
  ios: true
  windows:
    generate: true
    image_path: "assets/logo.png"
```

---

### Documentation Files

#### `README_LOGIN_SYSTEM.md`
Comprehensive documentation covering:
- Features overview
- Login credentials
- How to use the system
- Project structure
- Future enhancements
- Security notes

#### `QUICK_START_GUIDE.md`
Quick reference with:
- What's implemented
- How to run
- Testing procedures
- Troubleshooting
- Build commands

#### `IMPLEMENTATION_SUMMARY.md`
Implementation details:
- Completed tasks
- Files created
- UI/UX features
- Testing status
- Configuration details

---

## 🔄 Data Flow Diagram

```
┌─────────────────┐
│  Login Screen   │
│  (Entry Point)  │
└────────┬────────┘
         │
         ↓
┌─────────────────┐
│  Auth Service   │
│  Validation     │
└────────┬────────┘
         │
    ┌────┴────┐
    ↓         ↓
┌────────┐  ┌────────┐
│ Admin  │  │  User  │
│Dashboard│  │Dashboard│
└────────┘  └────────┘
    │            │
    ↓            ↓
 Manage       View
  Users      Features
```

## 🎯 Key Relationships

### Component Dependencies:

```
main.dart
  └→ LoginScreen
       ├→ AuthService
       ├→ AdminDashboard
       │    ├→ AuthService
       │    └→ User Model
       └→ UserDashboard
            └→ AuthService

AuthService
  └→ User Model
```

### Import Structure:

```
Screens import:
  - models/user_model.dart
  - services/auth_service.dart
  - Other screens (for navigation)

Services import:
  - models/user_model.dart

Models:
  - No imports (pure data)
```

## 📊 File Sizes (Approximate)

```
lib/main.dart                     ~40 lines
lib/models/user_model.dart        ~30 lines
lib/services/auth_service.dart    ~120 lines
lib/screens/login_screen.dart     ~200 lines
lib/screens/admin_dashboard.dart  ~300 lines
lib/screens/user_dashboard.dart   ~280 lines
```

## 🎨 Asset Organization

```
assets/
├── logo.png                 # Used in:
│                           #   - Login screen header
│                           #   - App icon (all platforms)
│                           #   - Future: About page
│
└── Construction.jpg        # Reserved for:
                           #   - Background images
                           #   - Feature illustrations
                           #   - Future features
```

## 🔐 Security Architecture

```
Login Attempt
    ↓
AuthService
    ├→ Check if admin credentials
    │    └→ Grant admin access
    │
    └→ Check user credentials
         ├→ User found → Grant user access
         └→ Not found → Deny access
```

## 🚀 Navigation Flow

```
App Start
    ↓
LoginScreen
    ├→ [Admin Login] → AdminDashboard
    │                     ├→ Add User
    │                     ├→ Delete User
    │                     └→ Logout → LoginScreen
    │
    └→ [User Login] → UserDashboard
                         ├→ Access Features
                         └→ Logout → LoginScreen
```

## 📱 Platform-Specific Files

### Windows (Primary Platform)
```
windows/
├── runner/
│   ├── resources/
│   │   └── app_icon.ico      # Generated from logo.png
│   └── main.cpp
└── CMakeLists.txt
```

### Android
```
android/app/src/main/
├── res/
│   ├── mipmap-hdpi/          # App icons
│   ├── mipmap-mdpi/
│   ├── mipmap-xhdpi/
│   ├── mipmap-xxhdpi/
│   └── mipmap-xxxhdpi/
└── AndroidManifest.xml
```

### iOS
```
ios/Runner/
├── Assets.xcassets/
│   └── AppIcon.appiconset/   # App icons
└── Info.plist
```

## 🎯 Quick Navigation Guide

| To Find...                  | Go To...                              |
|----------------------------|---------------------------------------|
| App configuration          | `pubspec.yaml`                        |
| App entry point            | `lib/main.dart`                       |
| Login logic                | `lib/services/auth_service.dart`      |
| Login UI                   | `lib/screens/login_screen.dart`       |
| Admin features             | `lib/screens/admin_dashboard.dart`    |
| User features              | `lib/screens/user_dashboard.dart`     |
| User data structure        | `lib/models/user_model.dart`          |
| App logo                   | `assets/logo.png`                     |
| Documentation              | `*.md` files in root                  |
| Tests                      | `test/widget_test.dart`               |

## 💡 Tips for Navigation

1. **Starting Point:** Always begin with `lib/main.dart`
2. **UI Changes:** Look in `lib/screens/`
3. **Business Logic:** Check `lib/services/`
4. **Data Structures:** See `lib/models/`
5. **Assets:** Find in `assets/` folder
6. **Platform Specific:** Navigate to respective platform folders

---

**Last Updated:** November 27, 2026  
**Version:** 1.0.0  
**Maintainer:** PW Tender Development Team
