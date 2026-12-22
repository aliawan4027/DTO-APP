# 🚀 How to Run - PW Tender Application

## ✅ Prerequisites Check

Your Flutter environment is ready! ✓
- Flutter SDK: 3.41.2 ✓
- Windows Version: 11 (26H1) ✓
- Visual Studio Build Tools: 2026 18.3.2 ✓

## 🎯 Running the Application (3 Simple Steps)

### Step 1: Open Terminal in Project Directory
```bash
cd c:\Users\New\Desktop\PW_Tender_Application\pw_tender_application
```

### Step 2: Run the App
```bash
flutter run -d windows
```

### Step 3: Wait for Build
The app will build and launch automatically (first build takes ~2-3 minutes)

---

## 🔐 First Time Login Guide

### Admin Login (Test Admin Features)

1. **Launch the app** - You'll see the login screen with your logo
2. **Enter credentials:**
   - Username: `admin`
   - Password: `admin123`
3. **Click LOGIN**
4. **You're in!** - Admin Dashboard will open

### What You Can Do as Admin:

✅ **Create Users:**
1. Click the blue **"+ ADD USER"** button (bottom right)
2. Enter a username (e.g., `john`)
3. Enter a password (e.g., `pass123`)
4. Click **"Add User"**
5. User appears in the list!

✅ **Delete Users:**
1. Find the user in the list
2. Click the red **trash icon** on the right
3. Click **"Delete"** to confirm
4. User is removed!

✅ **Logout:**
1. Click the **logout icon** (top right corner)
2. Back to login screen

---

### User Login (Test User Features)

**Prerequisites:** Create a user first using admin dashboard

1. **Logout from admin** (if logged in)
2. **Enter user credentials:**
   - Username: (the one you created)
   - Password: (the one you set)
3. **Click LOGIN**
4. **User Dashboard opens!**

### What You Can Do as User:

- View personalized welcome message
- Access feature cards (Tenders, Reports, Documents, Settings)
- View user information
- Logout

---

## 🎨 Visual Guide - What to Expect

### Login Screen
```
┌─────────────────────────┐
│      [YOUR LOGO]        │
│                         │
│  PW Tender Application  │
│   Sign in to continue   │
│                         │
│  ┌──────────────────┐  │
│  │ Username         │  │
│  └──────────────────┘  │
│                         │
│  ┌──────────────────┐  │
│  │ Password    👁   │  │
│  └──────────────────┘  │
│                         │
│  ┌──────────────────┐  │
│  │      LOGIN       │  │
│  └──────────────────┘  │
│                         │
│   Admin Credentials:    │
│ Username: admin         │
│ Password: admin123      │
└─────────────────────────┘
```

### Admin Dashboard
```
┌─────────────────────────┐
│ Admin Dashboard    [🚪] │ ← Logout
├─────────────────────────┤
│  👤 Welcome, Admin      │
│     Total Users: 2      │
├─────────────────────────┤
│ 👤 john                 │
│    Created: 27/11/26    │ [🗑️]
├─────────────────────────┤
│ 👤 sarah                │
│    Created: 27/11/26    │ [🗑️]
└─────────────────────────┘
              [+ ADD USER] ← Click to add users
```

### User Dashboard
```
┌─────────────────────────┐
│ User Dashboard     [🚪] │ ← Logout
├─────────────────────────┤
│  👤 Welcome, John!      │
│   PW Tender Access      │
├─────────────────────────┤
│ ┌─────┐  ┌─────┐       │
│ │📄   │  │📊   │       │
│ │Tender│  │Report│      │
│ └─────┘  └─────┘       │
│ ┌─────┐  ┌─────┐       │
│ │📁   │  │⚙️   │       │
│ │Docs │  │Config│      │
│ └─────┘  └─────┘       │
├─────────────────────────┤
│ ℹ️ Information          │
│ Username: john          │
│ Account Type: User      │
│ Status: Active          │
└─────────────────────────┘
```

---

## 🧪 Testing Checklist

### ✅ Basic Tests

- [ ] App launches successfully
- [ ] Logo appears on login screen
- [ ] Can type in username field
- [ ] Can type in password field
- [ ] Password toggle works (eye icon)
- [ ] Admin login works (admin/admin123)
- [ ] Admin dashboard displays
- [ ] Can create a new user
- [ ] New user appears in list
- [ ] Can delete a user
- [ ] User disappears from list
- [ ] Can logout from admin
- [ ] Can login as created user
- [ ] User dashboard displays
- [ ] Can logout from user
- [ ] Invalid credentials show error
- [ ] App icon shows your logo

---

## 🎮 Quick Commands Reference

### Run App
```bash
# Run on Windows
flutter run -d windows

# Run on any device (interactive selection)
flutter run

# Run in release mode (faster)
flutter run --release -d windows
```

### Development Commands
```bash
# Clean build (if issues occur)
flutter clean
flutter pub get
flutter run -d windows

# Check for errors
flutter analyze

# Run tests
flutter test

# Build executable
flutter build windows
```

### App Icon Commands
```bash
# Regenerate app icons (if logo.png changes)
flutter pub get
flutter pub run flutter_launcher_icons
```

---

## 🐛 Troubleshooting

### Problem: App won't start
**Solution:**
```bash
flutter clean
flutter pub get
flutter run -d windows
```

### Problem: Logo doesn't appear
**Solution:**
1. Check `assets/logo.png` exists
2. Run:
```bash
flutter clean
flutter pub get
flutter run -d windows
```

### Problem: "Invalid credentials" with correct admin password
**Solution:**
- Ensure you're using exactly: `admin` and `admin123`
- Check for extra spaces
- Username and password are case-sensitive

### Problem: User not found after creation
**Solution:**
- Data is stored in memory only
- Closing the app clears all users
- Recreate the user after restart

### Problem: Build fails
**Solution:**
1. Check Flutter version:
```bash
flutter doctor
```
2. Update if needed:
```bash
flutter upgrade
```
3. Clean and rebuild:
```bash
flutter clean
flutter pub get
flutter run -d windows
```

---

## 🌟 Feature Testing Guide

### Test 1: Admin Creates User
1. Login as admin
2. Click "+ ADD USER"
3. Username: `testuser1`
4. Password: `test123`
5. Click "Add User"
6. ✅ Check: User appears in list

### Test 2: Admin Deletes User
1. Find `testuser1` in list
2. Click red trash icon
3. Click "Delete"
4. ✅ Check: User removed from list

### Test 3: User Login
1. Create user `testuser2` / `pass456`
2. Logout from admin
3. Login with `testuser2` / `pass456`
4. ✅ Check: User dashboard opens

### Test 4: Error Handling
1. Try login with wrong password
2. ✅ Check: Red error message appears
3. Try creating duplicate username
4. ✅ Check: Error message shows

### Test 5: Navigation
1. Login as admin
2. Click logout
3. ✅ Check: Returns to login
4. Login as user
5. Click logout
6. ✅ Check: Returns to login

---

## 📊 Performance Tips

### Fast Development
```bash
# Hot reload: Save file (Ctrl+S)
# Hot restart: Type 'r' in terminal
# Full restart: Type 'R' in terminal
# Quit: Type 'q' in terminal
```

### Build Executable
```bash
# Create standalone Windows app
flutter build windows

# Find executable at:
# build\windows\x64\runner\Release\pw_tender_application.exe
```

---

## 🎯 Next Steps After Running

1. **Test all features** using the checklist above
2. **Create multiple users** to test the system
3. **Try different scenarios** (wrong passwords, duplicate usernames)
4. **Explore both dashboards** (admin and user)
5. **Check the documentation** files for more details

---

## 📚 Documentation Files

After running, refer to these files for more information:

1. **QUICK_START_GUIDE.md** - Quick reference
2. **README_LOGIN_SYSTEM.md** - Detailed documentation
3. **IMPLEMENTATION_SUMMARY.md** - What's been built
4. **PROJECT_STRUCTURE.md** - Code organization

---

## 🎉 You're Ready!

Your application is fully set up and ready to run. Just execute:

```bash
flutter run -d windows
```

And start testing! 🚀

---

**Need Help?**
- Check the troubleshooting section above
- Review the documentation files
- Examine the code comments in source files

**Version:** 1.0.0  
**Last Updated:** November 27, 2026  
**Status:** ✅ Ready to Run
