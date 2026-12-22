# History/Activity Log System

## Summary

A complete activity logging system for PW Tender Application with **separate views for users and admins**.

## What's Included

### 📁 Core Files Created

1. **Data Model** (`lib/data/models/activity_log.dart`)
   - `ActivityAction` enum with 18+ action types
   - `ActivityLog` class for storing log entries
   - Automatic formatting utilities

2. **Repository** (`lib/data/repositories/activity_log_repository.dart`)
   - `LocalActivityLogRepository` - CRUD operations for logs
   - Stored in SharedPreferences (ready for backend migration)

3. **Provider** (`lib/core/providers/activity_log_provider.dart`)
   - `activityLogControllerProvider` - Main controller
   - `allActivityLogsProvider` - Get all logs
   - `userActivityLogsProvider` - Get user-specific logs
   - `activityLogRepositoryProvider` - Repository singleton

4. **UI Components**
   - **User Dashboard**: `lib/features/dashboard/widgets/user_activity_log_table.dart`
     - Shows project-related activities only
     - Filtered automatically to user-side actions
   
   - **Admin Dashboard**: `lib/features/admin/presentation/widgets/history_log_table.dart`
     - Shows system/user management activities
     - Filtered automatically to admin-side actions
     - Shows "PERFORMED BY", "TARGET", and changes
   
   - **Details Dialog**: `lib/features/admin/presentation/widgets/activity_details_dialog.dart`
     - Full details view on "View Details" click
     - Shows before/after changes
     - Beautiful formatted display

5. **Section Components** (Ready to drop into dashboards)
   - `lib/features/dashboard/widgets/activity_log_section.dart` - User dashboard section
   - `lib/features/admin/presentation/widgets/admin_history_section.dart` - Admin dashboard section

## Key Features

✅ **Automatic Filtering**
- User logs show only project-related activities
- Admin logs show only system/user management activities
- No manual filtering needed in views

✅ **Rich Activity Types**
- **User Actions**: Project created/edited/deleted, comments, files, reviewers
- **Admin Actions**: User management, price updates, role changes, login/logout

✅ **Before/After Changes**
- Tracks what changed during edits
- Shows old vs new values
- Color-coded (red=old, green=new)

✅ **Responsive Design**
- Works on all screen sizes
- Horizontal scroll on mobile
- Adaptive column widths

✅ **User-Friendly Details**
- Click "View Details" to see full information
- Shows timestamps, status, description
- Beautiful dialog with all context

## Two Different Views

### 👤 User Dashboard Activity Log
Shows what the user did with projects:
- ✨ Project Created
- ✏️ Project Edited
- 📊 Status Changed
- 💬 Comment Added
- 📤 File Uploaded
- 🔍 Reviewer Assigned

**Columns**: ACTION | DATE | TIME | STATUS | VIEW DETAILS

### 👨‍💼 Admin Dashboard System Activity
Shows system and user management activities:
- 👤 User Created
- 👤✏️ User Edited
- 👤❌ User Deleted
- 💰 Price Updated
- 👑 Role Changed
- ⚙️ Status Changed

**Columns**: ACTION | PERFORMED BY | TARGET | DATE | TIME | STATUS | VIEW DETAILS

## Quick Start

### 1. Add to User Dashboard

```dart
// In user_dashboard_screen.dart
import '../widgets/user_activity_log_table.dart';

// Add to dashboard body:
Padding(
  padding: EdgeInsets.only(top: gap),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Your Activity History', style: AppTheme.heading3),
      SizedBox(height: 12),
      const UserActivityLogTable(maxRows: 10),
    ],
  ),
)
```

### 2. Add to Admin Dashboard

```dart
// In admin_dashboard_screen.dart
import 'widgets/history_log_table.dart';

// Add to dashboard content:
Padding(
  padding: const EdgeInsets.only(top: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('System Activity Log', style: AppTheme.heading3),
      const SizedBox(height: 12),
      const HistoryLogTable(maxRows: 15),
    ],
  ),
)
```

### 3. Log Actions Throughout App

```dart
// Anywhere with access to ref:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.projectCreated,
  description: 'Created new tender',
  projectKey: 'proj-123',
  projectName: 'Office Building',
  status: 'Success',
);
```

## File Structure

```
lib/
├── data/
│   ├── models/
│   │   └── activity_log.dart (new)
│   └── repositories/
│       └── activity_log_repository.dart (new)
├── core/
│   └── providers/
│       └── activity_log_provider.dart (new)
├── features/
│   ├── dashboard/
│   │   └── widgets/
│   │       ├── user_activity_log_table.dart (new)
│   │       ├── activity_log_section.dart (new)
│   │       └── ... (existing)
│   └── admin/
│       └── presentation/
│           └── widgets/
│               ├── history_log_table.dart (new - updated)
│               ├── activity_details_dialog.dart (new)
│               ├── admin_history_section.dart (new)
│               └── ... (existing)
```

## Activity Action Types

### User-Side (8 actions)
- `projectCreated` - New project created
- `projectEdited` - Project details edited
- `projectDeleted` - Project removed
- `projectStatusChanged` - Status changed
- `commentAdded` - Comment added
- `fileUploaded` - File attached
- `fileDeleted` - File removed
- `reviewerAssigned` - Reviewers assigned

### Admin-Side (10 actions)
- `userCreated` - New user created
- `userEdited` - User profile edited
- `userDeleted` - User removed
- `userLogin` - Login event
- `userLogout` - Logout event
- `priceUpdated` - Price changed
- `userRoleChanged` - Role modified
- `userStatusChanged` - Status changed
- `systemConfigChanged` - Config updated
- Plus: `userLogin`, `userLogout` for auth events

## Usage Examples

See `LOGGING_EXAMPLES.md` for comprehensive integration examples across the app.

## Integration Guide

See `HISTORY_LOG_INTEGRATION.md` for detailed integration instructions.

## Data Storage

Currently uses **SharedPreferences** (local JSON storage):
- Logs stored as JSON array
- Automatically sorted by timestamp
- Ready for backend migration

Future: Migrate to Firebase/API for:
- Cloud storage
- Multi-device sync
- Advanced querying
- Retention policies

## Status Colors in UI

- 🟢 **Green** (Success) - Action completed successfully
- 🔴 **Red** (Failed) - Action failed
- 🟠 **Orange** (Pending) - Action in progress
- 🔵 **Gray** (Unknown) - Unknown status

## Customization

### Change max rows displayed
```dart
UserActivityLogTable(maxRows: 20) // Show 20 rows instead of 10
```

### Filter logs by type
```dart
// In provider, add filter:
final logs = await repository.getAllLogs();
final filtered = logs.where((log) => 
  log.action.isAdminAction // or isUserAction
).toList();
```

### Export logs
```dart
// Add export function:
final logs = await repository.getAllLogs();
final csv = logsToCSV(logs);
// Save/share CSV
```

## Performance

- Logs are paginated (default 10-15 rows per view)
- Filtering happens at provider level
- Lazy loading with FutureProvider
- Minimal UI rebuilds
- Efficient storage in SharedPreferences

## Next Steps

1. ✅ Models and repository created
2. ✅ Providers set up
3. ✅ UI tables implemented
4. ✅ Details dialog ready
5. 🔲 Integrate tables into dashboards
6. 🔲 Add logging to project operations
7. 🔲 Add logging to user management
8. 🔲 Add logging to auth events
9. 🔲 Consider backend migration

## Questions?

Refer to:
- `HISTORY_LOG_INTEGRATION.md` - Integration instructions
- `LOGGING_EXAMPLES.md` - Code examples
- Inline documentation in code files
