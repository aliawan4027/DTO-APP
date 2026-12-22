# Activity Logging Examples

This document shows how to integrate activity logging throughout the app.

## Project Creation

**Location**: `lib/features/projects/presentation/create_project_screen.dart`

```dart
// In the create project handler:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.projectCreated,
  description: 'Created new tender project: ${formState.name}',
  projectKey: newProject.projectKey,
  projectName: newProject.name,
  status: 'Success',
);
```

## Project Editing

**Location**: `lib/features/project_details/widgets/project_edit_panel.dart`

```dart
// When saving edits:
final changes = <String, dynamic>{};

if (original.name != _draft.name) {
  changes['name'] = {
    'before': original.name,
    'after': _draft.name,
  };
}

if (original.status != _draft.status) {
  changes['status'] = {
    'before': original.status.displayName,
    'after': _draft.status.displayName,
  };
}

if (original.localPrice != _draft.localPrice) {
  changes['localPrice'] = {
    'before': original.localPrice,
    'after': _draft.localPrice,
  };
}

// Log the change
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.projectEdited,
  description: 'Updated tender project: ${_draft.name}',
  projectKey: _draft.projectKey,
  projectName: _draft.name,
  changes: changes.isNotEmpty ? changes : null,
  status: 'Success',
);
```

## Project Status Change

**Location**: `lib/features/project_details/widgets/project_card_header.dart`

```dart
// When status is changed:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.projectStatusChanged,
  description: 'Changed project status from ${oldStatus} to ${newStatus}',
  projectKey: project.projectKey,
  projectName: project.name,
  changes: {
    'status': {
      'before': oldStatus.displayName,
      'after': newStatus.displayName,
    }
  },
  status: 'Success',
);
```

## Comment Added

**Location**: `lib/features/project_details/widgets/project_comments_drawer.dart`

```dart
// When adding a comment:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.commentAdded,
  description: 'Added comment to project',
  projectKey: project.projectKey,
  projectName: project.name,
  status: 'Success',
);
```

## User Management (Admin)

### Create User

**Location**: `lib/features/admin/presentation/widgets/add_edit_user_dialog.dart`

```dart
// When creating a new user:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userCreated,
  description: 'Created new user account: ${username}',
  targetUserId: newUser.id,
  targetUserName: newUser.username,
  changes: {
    'role': {'before': 'None', 'after': role},
    'status': {'before': 'Inactive', 'after': 'Active'},
  },
  status: 'Success',
);
```

### Edit User

**Location**: `lib/features/admin/presentation/widgets/add_edit_user_dialog.dart`

```dart
// When editing a user:
final changes = <String, dynamic>{};

if (original.fullName != edited.fullName) {
  changes['fullName'] = {
    'before': original.fullName ?? 'None',
    'after': edited.fullName ?? 'None',
  };
}

if (original.role != edited.role) {
  changes['role'] = {
    'before': original.role,
    'after': edited.role,
  };
}

if (original.isActive != edited.isActive) {
  changes['status'] = {
    'before': original.isActive ? 'Active' : 'Inactive',
    'after': edited.isActive ? 'Active' : 'Inactive',
  };
}

await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userEdited,
  description: 'Updated user account: ${edited.username}',
  targetUserId: edited.id,
  targetUserName: edited.username,
  changes: changes.isNotEmpty ? changes : null,
  status: 'Success',
);
```

### Delete User

**Location**: `lib/features/admin/presentation/admin_dashboard_screen.dart`

```dart
// When deleting a user:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userDeleted,
  description: 'Deleted user account: ${user.username}',
  targetUserId: user.id,
  targetUserName: user.username,
  status: 'Success',
);
```

### Role Change

**Location**: `lib/features/admin/presentation/admin_dashboard_screen.dart`

```dart
// When changing user role:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userRoleChanged,
  description: 'Changed user role: ${user.username}',
  targetUserId: user.id,
  targetUserName: user.username,
  changes: {
    'role': {
      'before': oldRole,
      'after': newRole,
    }
  },
  status: 'Success',
);
```

## User Login/Logout

**Location**: `lib/core/providers/auth_provider.dart`

```dart
// On successful login:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userLogin,
  description: 'User logged in',
  status: 'Success',
);

// On logout:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.userLogout,
  description: 'User logged out',
  status: 'Success',
);
```

## Price Updates (Admin)

**Location**: `lib/features/project_details/widgets/project_edit_panel.dart`

```dart
// When admin updates prices:
final changes = <String, dynamic>{};

if (original.localPrice != _draft.localPrice) {
  changes['localPrice'] = {
    'before': original.localPrice,
    'after': _draft.localPrice,
  };
}

if (original.osPrice != _draft.osPrice) {
  changes['osPrice'] = {
    'before': original.osPrice,
    'after': _draft.osPrice,
  };
}

await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.priceUpdated,
  description: 'Updated pricing for project: ${_draft.name}',
  projectKey: _draft.projectKey,
  projectName: _draft.name,
  changes: changes.isNotEmpty ? changes : null,
  status: 'Success',
);
```

## File Operations

### Upload File

**Location**: `lib/features/project_details/widgets/project_comments_drawer.dart`

```dart
// When uploading a file:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.fileUploaded,
  description: 'Uploaded file: ${fileName}',
  projectKey: project.projectKey,
  projectName: project.name,
  status: 'Success',
);
```

### Delete File

**Location**: `lib/features/project_details/widgets/project_comments_drawer.dart`

```dart
// When deleting a file:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.fileDeleted,
  description: 'Deleted file: ${fileName}',
  projectKey: project.projectKey,
  projectName: project.name,
  status: 'Success',
);
```

## Reviewer Assignment

**Location**: `lib/features/project_details/widgets/project_edit_panel.dart`

```dart
// When assigning reviewers:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.reviewerAssigned,
  description: 'Assigned reviewers to project: ${project.name}',
  projectKey: project.projectKey,
  projectName: project.name,
  changes: {
    'estimator': {'before': oldEstimator ?? 'None', 'after': newEstimator},
    'reviewer1': {'before': oldReviewer1 ?? 'None', 'after': newReviewer1},
    'reviewer2': {'before': oldReviewer2 ?? 'None', 'after': newReviewer2},
  },
  status: 'Success',
);
```

## Error Handling

```dart
// When an action fails:
await ref.read(activityLogControllerProvider.notifier).logAction(
  action: ActivityAction.projectEdited,
  description: 'Failed to update project: ${reason}',
  projectKey: project.projectKey,
  projectName: project.name,
  status: 'Failed',
);
```

## Best Practices

1. **Always log actions** - Even if they fail, with appropriate status
2. **Include context** - Provide project name, user name, etc.
3. **Capture changes** - Use before/after format for edits
4. **Use correct action type** - Choose the most specific action
5. **Add descriptions** - Make logs human-readable
6. **Handle async** - Use `await` when logging
7. **Ref access** - Log from ConsumerWidgets or StateNotifiers with access to `ref`

## Notes

- Logging happens asynchronously - it won't block the UI
- If logging fails, it won't interrupt the main operation
- All logs are stored with timestamp automatically
- Current user is automatically captured from auth provider
- Empty descriptions will show generic text in logs
