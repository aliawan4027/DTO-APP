# History Log Integration Guide

## Overview

The history/activity log feature is now implemented with **two separate views**:

- **User Dashboard**: Shows project-related activities (project created, edited, commented, etc.)
- **Admin Dashboard**: Shows system/admin activities (user management, prices changed, roles changed, etc.)

## Architecture

### Models & Enums

**File**: `lib/data/models/activity_log.dart`

- `ActivityAction` enum with separate actions for user-side and admin-side
- `ActivityLog` class with fields for both user and admin context
- `isAdminAction` and `isUserAction` extension properties for filtering

### Repository

**File**: `lib/data/repositories/activity_log_repository.dart`

- `LocalActivityLogRepository` - Stores logs in SharedPreferences
- Methods: `getAllLogs()`, `getLogsByUser()`, `getLogsByProject()`, `addLog()`, `deleteLog()`

### Providers

**File**: `lib/core/providers/activity_log_provider.dart`

- `activityLogRepositoryProvider` - Provides repository instance
- `allActivityLogsProvider` - Get all logs
- `userActivityLogsProvider` - Get logs for specific user
- `projectActivityLogsProvider` - Get logs for specific project
- `activityLogControllerProvider` - Controller for logging actions

### UI Components

#### User Dashboard

**File**: `lib/features/dashboard/widgets/user_activity_log_table.dart`

- `UserActivityLogTable` - Main widget for user dashboard
- Automatically filters to show only **user-side actions** (project-related)
- Columns: ACTION, DATE, TIME, STATUS, VIEW DETAILS button
- Shows empty state when no activities

#### Admin Dashboard

**File**: `lib/features/admin/presentation/widgets/history_log_table.dart`

- `HistoryLogTable` - Main widget for admin dashboard
- Automatically filters to show only **admin-side actions** (user management, prices, etc.)
- Columns: ACTION, PERFORMED BY, TARGET, DATE, TIME, STATUS, VIEW DETAILS button
- Shows empty state when no activities

#### Details Dialog

**File**: `lib/features/admin/presentation/widgets/activity_details_dialog.dart`

- `ActivityDetailsDialog` - Shows full details when "View Details" is clicked
- Displays all information about the action
- Shows "Before/After" changes for edit operations
- Responsive and scrollable for long content

## Integration Steps

### 1. Add to User Dashboard

In `lib/features/dashboard/presentation/user_dashboard_screen.dart`:

```dart
import '../widgets/user_activity_log_table.dart';

// Inside the dashboard body, add:
Padding(
  padding: EdgeInsets.only(top: gap),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Your Activity History',
        style: AppTheme.heading3,
      ),
      SizedBox(height: 12),
      const UserActivityLogTable(maxRows: 10),
    ],
  ),
),
```

### 2. Add to Admin Dashboard

In `lib/features/admin/presentation/admin_dashboard_screen.dart`:

```dart
import 'widgets/history_log_table.dart';

// Inside the dashboard content, add:
Padding(
  padding: const EdgeInsets.only(top: 24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'System Activity Log',
        style: AppTheme.heading3,
      ),
      const SizedBox(height: 12),
      const HistoryLogTable(maxRows: 15),
    ],
  ),
),
```

## Logging Actions

To log an action from anywhere in the app, use the controller:

```dart
final activityLog = ref.read(activityLogControllerProvider.notifier);

// Log a project creation
await activityLog.logAction(
  action: ActivityAction.projectCreated,
  description: 'Created new tender project',
  projectKey: 'proj-123',
  projectName: 'Office Building',
  status: 'Success',
);

// Log a price update (admin)
await activityLog.logAction(
  action: ActivityAction.priceUpdated,
  description: 'Updated pricing for project',
  projectKey: 'proj-456',
  projectName: 'Commercial Complex',
  targetUserName: 'Admin User',
  changes: {
    'localPrice': {'before': 50000, 'after': 55000},
    'osPrice': {'before': 60000, 'after': 65000},
  },
  status: 'Success',
);

// Log a user creation (admin)
await activityLog.logAction(
  action: ActivityAction.userCreated,
  description: 'Created new user account',
  targetUserId: 'user-123',
  targetUserName: 'john.doe',
  changes: {
    'role': {'before': 'None', 'after': 'Estimator'},
    'status': {'before': 'Inactive', 'after': 'Active'},
  },
  status: 'Success',
);
```

## Activity Actions

### User-Side Actions (Project Related)
- `projectCreated` - New tender created
- `projectEdited` - Project details edited
- `projectDeleted` - Project deleted
- `projectStatusChanged` - Project status changed
- `commentAdded` - Comment added to project
- `fileUploaded` - File uploaded
- `fileDeleted` - File deleted
- `reviewerAssigned` - Reviewer assigned to project

### Admin-Side Actions (System/User Management)
- `userCreated` - New user created
- `userEdited` - User profile edited
- `userDeleted` - User deleted
- `userLogin` - User logged in
- `userLogout` - User logged out
- `priceUpdated` - Project prices changed
- `userRoleChanged` - User role changed
- `userStatusChanged` - User status changed
- `systemConfigChanged` - System configuration changed

## Features

### Automatic Filtering
- User logs are automatically filtered to show only user-side actions
- Admin logs are automatically filtered to show only admin-side actions
- No additional code needed in the views

### Responsive Design
- Tables are responsive and work on all screen sizes
- Horizontal scroll on smaller screens
- Column widths adjust based on screen width

### Details Dialog
- Click "View Details" to see full information
- Shows before/after changes for edit operations
- Displays project, user, timestamp, and other metadata
- Beautiful dialog design that matches app theme

### Sorting
- Logs are sorted by timestamp (most recent first)
- Automatically sorted at the repository level

## Data Storage

- Logs are stored in SharedPreferences locally
- In production, consider migrating to backend/Firebase
- Current implementation stores up to system limit

## Future Enhancements

1. **Backend Integration**: Replace SharedPreferences with Firebase/API
2. **Filtering UI**: Add filters for date range, action type, user, etc.
3. **Export**: Export logs to CSV/Excel
4. **Search**: Search logs by description or user
5. **Retention Policy**: Automatically delete old logs
6. **Real-time Sync**: WebSocket integration for real-time updates
7. **Advanced Analytics**: Charts and statistics from logs
8. **Audit Trail**: Legal-compliant audit trail generation

## Example Screenshots

### User Dashboard Activity Log
```
ACTION          | DATE        | TIME   | STATUS  | DETAILS
✏️ Project...  | Nov 30, ... | 14:32  | Success | [View]
💬 Comment...  | Nov 29, ... | 10:15  | Success | [View]
✨ Project...  | Nov 28, ... | 09:00  | Success | [View]
```

### Admin Dashboard Activity Log
```
ACTION          | PERFORMED BY | TARGET         | DATE | TIME  | STATUS  | DETAILS
👤 User Cr...  | Admin User   | john.doe       | 11/30| 14:32 | Success | [View]
💰 Price...    | Admin User   | Commercial...  | 11/29| 10:15 | Success | [View]
👑 Role Ch...  | Admin User   | jane.smith     | 11/28| 09:00 | Success | [View]
```

## Notes

- All timestamps are stored in UTC and formatted according to system locale
- The `maxRows` parameter controls how many rows are displayed (default: 10 for user, 15 for admin)
- Empty states show helpful messages when no logs exist
- Status colors: Green=Success, Red=Failed, Orange=Pending
