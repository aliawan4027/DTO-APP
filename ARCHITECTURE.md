# Activity Log System Architecture

## System Overview

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        PW TENDER APPLICATION                             │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                           │
│  USER DASHBOARD                        ADMIN DASHBOARD                   │
│  ┌────────────────────────────┐       ┌────────────────────────────┐    │
│  │                            │       │                            │    │
│  │ Project Activity Log       │       │ System Activity Log        │    │
│  │                            │       │                            │    │
│  │ [ActivityLogSection]       │       │ [AdminHistorySection]      │    │
│  │   └─ UserActivityLog       │       │   └─ HistoryLogTable       │    │
│  │      Table                 │       │      Table                 │    │
│  │                            │       │                            │    │
│  └────────────────────────────┘       └────────────────────────────┘    │
│           │                                     │                        │
│           └──────────────────┬──────────────────┘                        │
│                              │                                           │
│                    Both consume from:                                    │
│            ┌─────────────────────────────────┐                          │
│            │  activityLogControllerProvider  │                          │
│            └──────────────┬──────────────────┘                          │
│                           │                                              │
└───────────────────────────┼──────────────────────────────────────────────┘
                            │
                 ┌──────────┴──────────┐
                 │                     │
         ┌───────▼────────┐    ┌──────▼────────┐
         │ Query Providers│    │ Log Controller│
         ├────────────────┤    ├───────────────┤
         │ All Logs       │    │ logAction()   │
         │ User Logs      │    │ deleteLog()   │
         │ Project Logs   │    │ clearLogs()   │
         └───────┬────────┘    └──────┬────────┘
                 │                    │
                 └────────────┬───────┘
                              │
                   ┌──────────▼──────────┐
                   │ Activity Repository │
                   ├────────────────────┤
                   │ LocalActivityLog   │
                   │ Repository         │
                   └──────────┬─────────┘
                              │
                   ┌──────────▼──────────┐
                   │  SharedPreferences  │
                   │   (Local Storage)   │
                   └────────────────────┘
```

## Data Flow

### Logging an Action

```
1. Action occurs in app
   └─ Create project, Edit project, Add comment, etc.

2. Call logging method
   └─ await ref.read(activityLogControllerProvider.notifier)
       .logAction(...)

3. Controller processes
   └─ Gets current user from auth
   └─ Creates ActivityLog object
   └─ Calls repository.addLog()

4. Repository stores
   └─ Converts to JSON
   └─ Saves to SharedPreferences
   └─ Invalidates cache

5. UI updates
   └─ Providers notify listeners
   └─ Tables refresh with new log
   └─ Most recent log appears at top
```

### Reading Logs

```
User Dashboard View:
1. Widget builds (UserActivityLogTable)
   └─ Watches userActivityLogsProvider(userId)

2. Provider fetches
   └─ Calls repository.getAllLogs()
   └─ Filters to isUserAction == true
   └─ Sorts by timestamp (newest first)

3. UI renders
   └─ Maps logs to DataTable rows
   └─ Shows ACTION, DATE, TIME, STATUS, DETAILS

Admin Dashboard View:
1. Widget builds (HistoryLogTable)
   └─ Watches allActivityLogsProvider

2. Provider fetches
   └─ Calls repository.getAllLogs()
   └─ Filters to isAdminAction == true
   └─ Sorts by timestamp (newest first)

3. UI renders
   └─ Maps logs to DataTable rows
   └─ Shows ACTION, BY, TARGET, DATE, TIME, STATUS, DETAILS
```

### Viewing Details

```
1. User clicks "View Details" button
   └─ Triggers _showDetailsDialog(context, log)

2. Dialog opens (ActivityDetailsDialog)
   └─ Receives ActivityLog object

3. Dialog displays
   └─ Action icon and name
   └─ User information
   └─ Date and time
   └─ Status with color
   └─ Description
   └─ Project/User info (if applicable)
   └─ Before/After changes (if edit operation)
   └─ Device info (if available)
   └─ IP address (if available)

4. User can close dialog
   └─ Returns to table view
```

## Class Hierarchy

```
ActivityLog (class)
├── id: String
├── userId: String
├── userName: String
├── action: ActivityAction (enum)
├── timestamp: DateTime
├── projectKey: String?
├── projectName: String?
├── targetUserId: String?
├── targetUserName: String?
├── description: String
├── changes: Map<String, dynamic>?
├── ipAddress: String?
├── deviceInfo: String?
├── status: String?
│
└── Methods:
    ├── formattedDateTime
    ├── formattedDate
    ├── formattedTime
    ├── toJson()
    ├── fromJson()
    └── copyWith()


ActivityAction (enum)
├── User-Side Actions (8):
│  ├── projectCreated
│  ├── projectEdited
│  ├── projectDeleted
│  ├── projectStatusChanged
│  ├── commentAdded
│  ├── fileUploaded
│  ├── fileDeleted
│  └── reviewerAssigned
│
└── Admin-Side Actions (10):
   ├── userCreated
   ├── userEdited
   ├── userDeleted
   ├── userLogin
   ├── userLogout
   ├── priceUpdated
   ├── userRoleChanged
   ├── userStatusChanged
   ├── systemConfigChanged
   └── [Custom admin actions]
```

## Provider Structure

```
Core Providers:
├── activityLogRepositoryProvider
│   └─ Singleton instance of LocalActivityLogRepository
│
├── allActivityLogsProvider
│   ├─ FutureProvider
│   ├─ Fetches all logs from repository
│   └─ Sorted by timestamp (desc)
│
├── userActivityLogsProvider (family)
│   ├─ FutureProvider.family<List<ActivityLog>, String>
│   ├─ Parameter: userId
│   ├─ Filters to logs where userId matches
│   └─ Sorted by timestamp (desc)
│
├── projectActivityLogsProvider (family)
│   ├─ FutureProvider.family<List<ActivityLog>, String>
│   ├─ Parameter: projectKey
│   ├─ Filters to logs where projectKey matches
│   └─ Sorted by timestamp (desc)
│
└── activityLogControllerProvider
    ├─ StateNotifierProvider<ActivityLogController>
    ├─ State: AsyncValue<void>
    └─ Methods:
       ├── logAction()
       ├── deleteLog()
       └── clearAllLogs()
```

## Repository Operations

```
LocalActivityLogRepository
├── getAllLogs()
│   ├─ Reads from SharedPreferences
│   ├─ Deserializes JSON
│   ├─ Sorts by timestamp (desc)
│   └─ Returns List<ActivityLog>
│
├── getLogsByUser(userId)
│   ├─ Calls getAllLogs()
│   ├─ Filters where userId == parameter
│   └─ Returns List<ActivityLog>
│
├── getLogsByProject(projectKey)
│   ├─ Calls getAllLogs()
│   ├─ Filters where projectKey == parameter
│   └─ Returns List<ActivityLog>
│
├── addLog(log)
│   ├─ Fetches all logs
│   ├─ Appends new log
│   ├─ Serializes to JSON
│   ├─ Saves to SharedPreferences
│   └─ Invalidates provider cache
│
├── deleteLog(id)
│   ├─ Fetches all logs
│   ├─ Removes log with matching id
│   ├─ Serializes remaining logs
│   ├─ Saves to SharedPreferences
│   └─ Invalidates provider cache
│
└── clearAllLogs()
    ├─ Removes all logs from SharedPreferences
    └─ Invalidates provider cache
```

## UI Component Tree

### User Dashboard

```
UserDashboardScreen
└─ ActivityLogSection (wrapper)
   └─ UserActivityLogTable
      ├─ Header
      │  ├─ Title
      │  └─ View All button
      └─ _UserActivityTable
         ├─ DataTable
         │  ├─ Columns: ACTION | DATE | TIME | STATUS | DETAILS
         │  └─ Rows: (filtered user-side logs only)
         │     └─ DataCell x5 per log
         │        ├─ Action with icon
         │        ├─ Formatted date
         │        ├─ Formatted time
         │        ├─ Status badge (colored)
         │        └─ View Details button
         │
         └─ Empty State (when no logs)
            ├─ Icon
            ├─ Title: "No activity yet"
            └─ Subtitle
```

### Admin Dashboard

```
AdminDashboardScreen
└─ AdminHistorySection (wrapper)
   └─ HistoryLogTable
      ├─ Header
      │  ├─ Title
      │  └─ View All button
      └─ _HistoryTable
         ├─ DataTable
         │  ├─ Columns: ACTION | BY | TARGET | DATE | TIME | STATUS | DETAILS
         │  └─ Rows: (filtered admin-side logs only)
         │     └─ DataCell x7 per log
         │        ├─ Action with icon
         │        ├─ Performed by user
         │        ├─ Target user/project
         │        ├─ Formatted date
         │        ├─ Formatted time
         │        ├─ Status badge (colored)
         │        └─ View Details button
         │
         └─ Empty State (when no logs)
            ├─ Icon
            ├─ Title: "No activity yet"
            └─ Subtitle
```

### Details Dialog

```
ActivityDetailsDialog
├─ Header
│  ├─ Action icon
│  └─ Action name
│
├─ Content (SingleChildScrollView)
│  ├─ User info row
│  ├─ Divider
│  ├─ Date/Time row
│  ├─ Divider
│  ├─ Status row
│  ├─ Divider
│  ├─ Description
│  ├─ Project info (if applicable)
│  ├─ Device info (if available)
│  ├─ IP address (if available)
│  └─ Changes summary
│     └─ _ChangesSummary component
│        ├─ Change items (before/after)
│        └─ Color-coded values
│
└─ Actions
   └─ Close button
```

## State Management Flow

```
1. Action logged
   ├─ activityLogControllerProvider called
   └─ State → AsyncValue.loading()

2. Repository stores log
   ├─ Log saved to SharedPreferences
   └─ Cache invalidated

3. Providers notified
   ├─ allActivityLogsProvider listeners notified
   ├─ userActivityLogsProvider(userId) listeners notified
   └─ Tabs trigger rebuild

4. UI updates
   ├─ Tables refresh
   ├─ New log appears at top
   └─ Empty state disappears (if first log)

5. Status updated
   ├─ State → AsyncValue.data(null)
   └─ Ready for next action
```

## Filtering Logic

```
User-Side Actions:
├─ isUserAction == true
├─ Filters:
│  ├─ projectCreated
│  ├─ projectEdited
│  ├─ projectDeleted
│  ├─ projectStatusChanged
│  ├─ commentAdded
│  ├─ fileUploaded
│  ├─ fileDeleted
│  └─ reviewerAssigned
│
└─ Used by: UserActivityLogTable

Admin-Side Actions:
├─ isAdminAction == true
├─ Filters:
│  ├─ userCreated
│  ├─ userEdited
│  ├─ userDeleted
│  ├─ userLogin
│  ├─ userLogout
│  ├─ priceUpdated
│  ├─ userRoleChanged
│  ├─ userStatusChanged
│  └─ systemConfigChanged
│
└─ Used by: HistoryLogTable
```

## Storage Schema

### SharedPreferences Key
```
Key: 'activity_logs'
Type: List<String> (JSON array)

Format:
[
  {
    "id": "uuid-1",
    "userId": "user-123",
    "userName": "john.doe",
    "action": "ActivityAction.projectCreated",
    "timestamp": "2024-11-30T14:32:00.000Z",
    "projectKey": "proj-456",
    "projectName": "Office Building",
    "targetUserId": null,
    "targetUserName": null,
    "description": "Created new tender project",
    "changes": null,
    "ipAddress": null,
    "deviceInfo": null,
    "status": "Success"
  },
  ...
]
```

## Error Handling

```
Provider Errors:
├─ Repository fetch fails
│  └─ UI shows: "Error loading activity: [error]"
│
├─ JSON deserialization fails
│  └─ Logged to console
│  └─ Skipped, app continues
│
└─ Cache invalidation fails
   └─ Silently logged
   └─ App continues

User Actions:
├─ Logging fails
│  └─ State: AsyncValue.error(error)
│  └─ UI shows error
│
└─ Delete fails
   └─ Shows SnackBar error
   └─ State remains unchanged
```

## Performance Considerations

1. **Pagination**: Display 10-15 rows per view
2. **Filtering**: Done at provider level
3. **Sorting**: Done at repository level
4. **Caching**: Provider caches results
5. **Lazy Loading**: FutureProvider loads on demand
6. **Minimal Rebuilds**: Only tables rebuild on changes

## Future Architecture Enhancements

```
Current:
  App → Controller → Repository → SharedPreferences

Future v1 (Firebase):
  App → Controller → Repository → Firestore Cloud

Future v2 (REST API):
  App → Controller → Repository → API Backend

Future v3 (Real-time):
  App ↔ Controller ↔ Repository ↔ WebSocket Server
```

## Security Considerations

1. **Data Privacy**: Logs stored locally, no cloud by default
2. **User Context**: Current user auto-captured from auth provider
3. **Validation**: All inputs validated before logging
4. **Access Control**: Filtering enforced at provider level
5. **Audit Trail**: All changes tracked with timestamps

---

**Last Updated**: 2024-11-30
**Status**: Complete & Ready for Integration
