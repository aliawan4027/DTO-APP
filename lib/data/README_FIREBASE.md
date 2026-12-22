# Firebase Integration Guide for Project Details Module

This document outlines the Firebase/Firestore architecture for the Project Details module and the steps required to migrate from local JSON storage to Firebase.

## Firestore Data Model

### Collections Structure

```
projects (collection)
├── {projectKey} (document)
│   ├── Fields: all Project model fields
│   ├── revisions (subcollection)
│   │   └── {revisionId} (document)
│   │       └── Fields: revision letter, costs, changes, timestamps
│   ├── comments (subcollection)
│   │   └── {commentId} (document)
│   │       └── Fields: userUid, userName, text, createdAt
│   ├── activity (subcollection)
│   │   └── {activityId} (document)
│   │       └── Fields: action, field, previousValue, nextValue, userUid, timestamp
│   └── files (subcollection)
│       └── {fileId} (document)
│           └── Fields: fileName, filePath, sizeBytes, uploadedBy, uploadedAt
```

### Key Design Decisions

1. **projectKey as Document ID**: Use the UUID `projectKey` as the Firestore document ID for direct lookups
2. **Subcollections**: Comments, activity, files, and revisions are subcollections to keep them isolated and queryable independently
3. **Denormalization**: The main project document includes `displayId`, `baseId`, and `revision` for efficient filtering
4. **Timestamps**: All timestamps use Firestore ServerTimestamp for consistency

## Required Firestore Indexes

Create these composite indexes in the Firebase Console:

```
Collection: projects
- status (Ascending) + size (Ascending)
- status (Ascending) + updatedAt (Descending)
- estimatorUid (Ascending) + updatedAt (Descending)
- baseId (Ascending) + revision (Ascending)
- createdAt (Descending)
- updatedAt (Descending)

Collection: projects/{projectKey}/activity
- timestamp (Descending)

Collection: projects/{projectKey}/comments
- createdAt (Descending)

Collection: projects/{projectKey}/revisions
- revision (Ascending)
- savedAt (Descending)
```

## Security Rules Outline

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isAdmin() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    function isAssignedEstimator(projectData) {
      return isAuthenticated() && 
             projectData.estimatorUid == request.auth.uid;
    }
    
    // Projects collection
    match /projects/{projectKey} {
      // Read: authenticated users can read all projects
      allow read: if isAuthenticated();
      
      // Create: authenticated users can create
      allow create: if isAuthenticated() &&
                       request.resource.data.projectKey == projectKey &&
                       request.resource.data.createdBy == request.auth.uid;
      
      // Update: only assigned estimator or admin
      allow update: if isAuthenticated() &&
                       (isAdmin() || isAssignedEstimator(resource.data)) &&
                       // Version check for optimistic concurrency
                       request.resource.data.version == resource.data.version + 1;
      
      // Delete: admin only
      allow delete: if isAdmin();
      
      // Revisions subcollection
      match /revisions/{revisionId} {
        // Read: same as parent
        allow read: if isAuthenticated();
        
        // Create: when updating project with cost changes
        // Must be done atomically with project update
        allow create: if isAuthenticated() &&
                         (isAdmin() || isAssignedEstimator(get(/databases/$(database)/documents/projects/$(projectKey)).data));
        
        // Update: only to set isCurrent
        allow update: if isAuthenticated() &&
                         (isAdmin() || isAssignedEstimator(get(/databases/$(database)/documents/projects/$(projectKey)).data)) &&
                         request.resource.data.diff(resource.data).affectedKeys().hasOnly(['isCurrent']);
        
        // No delete
        allow delete: if false;
      }
      
      // Comments subcollection
      match /comments/{commentId} {
        allow read: if isAuthenticated();
        allow create: if isAuthenticated() &&
                         request.resource.data.userUid == request.auth.uid;
        allow delete: if isAuthenticated() &&
                         (isAdmin() || resource.data.userUid == request.auth.uid);
        allow update: if false; // Comments are immutable
      }
      
      // Activity log subcollection (append-only)
      match /activity/{activityId} {
        allow read: if isAuthenticated();
        allow create: if isAuthenticated(); // Created by repository during updates
        allow update, delete: if false; // Activity is immutable
      }
      
      // Files subcollection
      match /files/{fileId} {
        allow read: if isAuthenticated();
        allow create: if isAuthenticated() &&
                         request.resource.data.uploadedBy == request.auth.uid;
        allow delete: if isAuthenticated() &&
                         (isAdmin() || resource.data.uploadedBy == request.auth.uid);
        allow update: if false; // File metadata is immutable
      }
    }
  }
}
```

## Implementation Steps

### 1. Add Firebase Dependencies

Add to `pubspec.yaml`:

```yaml
dependencies:
  firebase_core: ^3.8.1
  cloud_firestore: ^5.5.0
  firebase_storage: ^12.3.6  # For file uploads
  firebase_auth: ^5.3.3      # If using Firebase Auth
```

### 2. Create Firebase Repository Implementations

Create these new files in `lib/data/repositories/`:

- `firebase_project_repository.dart`
- `firebase_comment_repository.dart`
- `firebase_activity_repository.dart`
- `firebase_revision_repository.dart`
- `firebase_file_repository.dart`

Each should implement the corresponding abstract repository interface.

### 3. Example: Firebase Project Repository

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project.dart';
import 'project_repository.dart';

class FirebaseProjectRepository implements ProjectRepository {
  final FirebaseFirestore _firestore;
  
  FirebaseProjectRepository(this._firestore);
  
  @override
  Stream<List<Project>> watchProjects() {
    return _firestore
        .collection('projects')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Project.fromJson({...doc.data(), 'projectKey': doc.id}))
            .toList());
  }
  
  @override
  Future<Project> updateProjectWithVersion({
    required Project before,
    required Project after,
    required String userUid,
  }) async {
    final docRef = _firestore.collection('projects').doc(after.projectKey);
    
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      
      if (!snapshot.exists) {
        throw Exception('Project not found');
      }
      
      final current = Project.fromJson(snapshot.data()!);
      
      // Version check
      if (current.version != before.version) {
        throw Exception('Version conflict');
      }
      
      // Check for cost changes
      final hasCostChange = kCostFields.any((field) {
        return _getFieldValue(before, field) != _getFieldValue(after, field);
      });
      
      if (hasCostChange) {
        // Create revision document
        final revisionRef = docRef.collection('revisions').doc();
        final revisionData = {
          'revision': after.revision,
          'displayId': after.displayId,
          'isCurrent': true,
          'savedAt': FieldValue.serverTimestamp(),
          'editedBy': userUid,
          'editorName': after.updatedBy,
          // ... cost fields
        };
        transaction.set(revisionRef, revisionData);
        
        // Create activity entries
        for (final field in kCostFields) {
          if (_getFieldValue(before, field) != _getFieldValue(after, field)) {
            final activityRef = docRef.collection('activity').doc();
            transaction.set(activityRef, {
              'projectKey': after.projectKey,
              'displayId': after.displayId,
              'action': 'revised',
              'field': field,
              'previousValue': _getFieldValue(before, field)?.toString(),
              'nextValue': _getFieldValue(after, field)?.toString(),
              'userUid': userUid,
              'userName': after.updatedBy ?? '',
              'timestamp': FieldValue.serverTimestamp(),
            });
          }
        }
      }
      
      // Update project document
      final updated = after.copyWith(
        version: current.version! + 1,
        updatedAt: DateTime.now(),
        updatedBy: userUid,
      );
      
      transaction.update(docRef, updated.toJson());
      
      return updated;
    });
  }
  
  // ... other methods
}
```

### 4. Update Provider Configuration

In `lib/core/providers/repositories_provider.dart`, change:

```dart
// FROM:
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return LocalProjectRepository();
});

// TO:
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final firestore = FirebaseFirestore.instance;
  return FirebaseProjectRepository(firestore);
});
```

Repeat for all repository providers in `lib/core/providers/repository_providers.dart`.

### 5. Initialize Firebase in main.dart

```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // Generated by FlutterFire CLI

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // ... rest of main
}
```

### 6. File Storage

For file attachments, use Firebase Storage:

```dart
class FirebaseFileRepository implements FileRepository {
  final FirebaseStorage _storage;
  final FirebaseFirestore _firestore;
  
  @override
  Future<ProjectFile> uploadFile({
    required String projectKey,
    required String fileName,
    required String localPath,
    required int sizeBytes,
    required String uploadedBy,
    required String uploaderName,
  }) async {
    final fileId = const Uuid().v4();
    final storageRef = _storage.ref().child('project_files/$projectKey/$fileId');
    
    // Upload file
    await storageRef.putFile(File(localPath));
    final downloadUrl = await storageRef.getDownloadURL();
    
    // Save metadata to Firestore
    final fileData = ProjectFile(
      id: fileId,
      projectKey: projectKey,
      fileName: fileName,
      filePath: downloadUrl,
      sizeBytes: sizeBytes,
      uploadedBy: uploadedBy,
      uploaderName: uploaderName,
      uploadedAt: DateTime.now(),
    );
    
    await _firestore
        .collection('projects')
        .doc(projectKey)
        .collection('files')
        .doc(fileId)
        .set(fileData.toJson());
    
    return fileData;
  }
}
```

## Testing Strategy

1. **Migration Script**: Create a one-time script to migrate existing local data to Firestore
2. **Dual Writing**: Temporarily write to both local and Firebase to verify data integrity
3. **Gradual Rollout**: Test with a subset of users first
4. **Monitoring**: Add logging to track repository calls and performance

## Performance Considerations

1. **Pagination**: The `listProjectsPaged` method uses Firestore cursors:
   ```dart
   Query query = _firestore
       .collection('projects')
       .orderBy('updatedAt', descending: true)
       .limit(limit);
   
   if (startAfter != null) {
     final lastDoc = await _firestore.collection('projects').doc(startAfter).get();
     query = query.startAfterDocument(lastDoc);
   }
   ```

2. **Offline Support**: Enable persistence for offline capability:
   ```dart
   await FirebaseFirestore.instance.settings = const Settings(
     persistenceEnabled: true,
     cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
   );
   ```

3. **Listeners**: Unsubscribe from streams when widgets are disposed to avoid memory leaks

## Cost Optimization

1. **Read Reduction**: Cache project lists client-side and only fetch updates
2. **Write Batching**: Batch multiple activity entries in one transaction
3. **Storage Rules**: Set size limits on file uploads (max 25MB as per requirements)
4. **Index Management**: Only create indexes actually used by queries

## Rollback Plan

If issues arise, rollback is simple:

1. Change providers back to `Local*Repository` implementations
2. No code changes needed in UI or business logic
3. Data remains in Firestore for future retry

This architecture ensures the Project Details module is fully Firebase-ready while maintaining the same interface and behavior.
