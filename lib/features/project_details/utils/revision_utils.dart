import '../../../data/models/project.dart';

/// Check if any cost fields changed between two projects
bool hasCostChanges(Project before, Project after) {
  for (final field in kCostFields) {
    if (_getFieldValue(before, field) != _getFieldValue(after, field)) {
      return true;
    }
  }
  return false;
}

/// Get list of changed cost fields
List<String> getChangedCostFields(Project before, Project after) {
  final changed = <String>[];

  for (final field in kCostFields) {
    if (_getFieldValue(before, field) != _getFieldValue(after, field)) {
      changed.add(field);
    }
  }

  return changed;
}

/// Get field value by name
double? _getFieldValue(Project project, String field) {
  switch (field) {
    case 'localPrice':
      return project.localPrice;
    case 'osPrice':
      return project.osPrice;
    case 'hrs':
      return project.hrs;
    case 'crs':
      return project.crs;
    case 'ratePerTon':
      return project.ratePerTon;
    case 'zp':
      return project.zp;
    case 'hdg':
      return project.hdg;
    default:
      return null;
  }
}

/// Get display name for cost field
String getCostFieldDisplayName(String field) {
  switch (field) {
    case 'localPrice':
      return 'Local Price';
    case 'osPrice':
      return 'OS Price';
    case 'hrs':
      return 'HRS';
    case 'crs':
      return 'CRS';
    case 'ratePerTon':
      return 'Rate Per Ton';
    case 'zp':
      return 'ZP';
    case 'hdg':
      return 'HDG';
    default:
      return field;
  }
}

/// Build changes map for revision
Map<String, dynamic> buildChangesMap(Project before, Project after) {
  final changes = <String, dynamic>{};

  for (final field in kCostFields) {
    final oldValue = _getFieldValue(before, field);
    final newValue = _getFieldValue(after, field);

    if (oldValue != newValue) {
      changes[field] = {
        'old': oldValue,
        'new': newValue,
        'delta': (newValue ?? 0) - (oldValue ?? 0),
      };
    }
  }

  return changes;
}

/// Get next revision letter
String getNextRevisionLetter(String current) {
  if (current.isEmpty) return 'A';

  final code = current.codeUnitAt(0);
  if (code >= 65 && code < 90) {
    // A-Y
    return String.fromCharCode(code + 1);
  }

  return 'Z'; // Max reached
}

/// Check if max revisions reached
bool isMaxRevisionsReached(String revision) {
  return revision == 'Z';
}

/// Get all changed fields (for activity log)
List<Map<String, String?>> getAllFieldChanges(Project before, Project after) {
  final changes = <Map<String, String?>>[];

  if (before.name != after.name) {
    changes.add({
      'action': 'edited',
      'field': 'name',
      'previousValue': before.name,
      'nextValue': after.name,
    });
  }

  if (before.status != after.status) {
    changes.add({
      'action': 'statusChanged',
      'field': 'status',
      'previousValue': before.status.displayName,
      'nextValue': after.status.displayName,
    });
  }

  if (before.size != after.size) {
    changes.add({
      'action': 'sizeChanged',
      'field': 'size',
      'previousValue': before.size?.displayName ?? 'None',
      'nextValue': after.size?.displayName ?? 'None',
    });
  }

  // Add more field comparisons as needed
  if (before.liveStage != after.liveStage) {
    changes.add({
      'action': 'edited',
      'field': 'liveStage',
      'previousValue': before.liveStage?.displayName,
      'nextValue': after.liveStage?.displayName,
    });
  }

  if (before.estimator != after.estimator) {
    changes.add({
      'action': 'edited',
      'field': 'estimator',
      'previousValue': before.estimator,
      'nextValue': after.estimator,
    });
  }

  return changes;
}
