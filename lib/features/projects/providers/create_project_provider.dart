import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/project.dart';

/// Form state for create project
class CreateProjectFormState {
  final String projectName;
  final String? source;
  final ProjectStatus? status;
  final LiveStage? liveStage;
  final List<String> tenderers;
  final String? category;
  final String? department;
  final String? estimator;
  final DateTime? dueOn;
  final DateTime? assignedOn;
  final String scope;
  final List<String> buildingLabels; // Building labels for steel calculator
  final String contacts;
  final String comments;
  final String? state;
  final String address;
  final double? latitude;
  final double? longitude;
  final String distance;

  final Set<String> touchedFields;

  const CreateProjectFormState({
    this.projectName = '',
    this.source,
    this.status,
    this.liveStage,
    this.tenderers = const [],
    this.category,
    this.department,
    this.estimator,
    this.dueOn,
    this.assignedOn,
    this.scope = '',
    this.buildingLabels = const ['A', 'B', 'C'], // Default to A, B, C
    this.contacts = '',
    this.comments = '',
    this.state,
    this.address = '',
    this.latitude,
    this.longitude,
    this.distance = '',
    this.touchedFields = const {},
  });

  CreateProjectFormState copyWith({
    String? projectName,
    String? source,
    ProjectStatus? status,
    LiveStage? liveStage,
    List<String>? tenderers,
    String? category,
    String? department,
    String? estimator,
    DateTime? dueOn,
    DateTime? assignedOn,
    String? scope,
    List<String>? buildingLabels,
    String? contacts,
    String? comments,
    String? state,
    String? address,
    double? latitude,
    double? longitude,
    String? distance,
    Set<String>? touchedFields,
  }) {
    return CreateProjectFormState(
      projectName: projectName ?? this.projectName,
      source: source ?? this.source,
      status: status ?? this.status,
      liveStage: liveStage ?? this.liveStage,
      tenderers: tenderers ?? this.tenderers,
      category: category ?? this.category,
      department: department ?? this.department,
      estimator: estimator ?? this.estimator,
      dueOn: dueOn ?? this.dueOn,
      assignedOn: assignedOn ?? this.assignedOn,
      scope: scope ?? this.scope,
      buildingLabels: buildingLabels ?? this.buildingLabels,
      contacts: contacts ?? this.contacts,
      comments: comments ?? this.comments,
      state: state ?? this.state,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distance: distance ?? this.distance,
      touchedFields: touchedFields ?? this.touchedFields,
    );
  }

  /// Calculate completion count
  int get completedCount {
    int count = 0;
    if (projectName.isNotEmpty) count++;
    if (source != null) count++;
    if (status != null) count++;
    // Live Stage removed - not counted on creation
    if (tenderers.isNotEmpty) count++;
    if (category != null) count++;
    if (department != null) count++;
    if (estimator != null) count++;
    if (dueOn != null) count++;
    if (assignedOn != null) count++;
    // scope removed - not required anymore
    if (contacts.isNotEmpty) count++;
    if (comments.isNotEmpty) count++;
    if (state != null) count++;
    if (address.isNotEmpty && latitude != null) count++;
    final distanceNum = double.tryParse(distance);
    if (distance.isNotEmpty && distanceNum != null && distanceNum > 0) count++;
    return count;
  }

  /// Total required fields (14, scope not required)
  int get totalCount => 14;

  /// Check if form is valid
  bool get isValid {
    // Check distance is a valid number > 0
    final distanceValid =
        distance.isNotEmpty &&
        double.tryParse(distance) != null &&
        double.parse(distance) > 0;

    return completedCount == totalCount && distanceValid;
  }

  /// Get list of missing field names
  List<String> get missingFields {
    final missing = <String>[];
    if (projectName.isEmpty) missing.add('Project Name');
    if (source == null) missing.add('Source');
    if (status == null) missing.add('Project Status');
    // Live Stage removed - not required on creation
    if (tenderers.isEmpty) missing.add('Tenderers');
    if (category == null) missing.add('Cat');
    if (department == null) missing.add('Dept');
    if (estimator == null) missing.add('Estimator Name');
    if (dueOn == null) missing.add('Due On');
    if (assignedOn == null) missing.add('Assigned On');
    // scope removed - not required anymore
    if (contacts.isEmpty) missing.add('Contacts');
    if (comments.isEmpty) missing.add('Comments');
    if (state == null) missing.add('State');
    if (address.isEmpty || latitude == null) missing.add('Address');
    final distanceNum = double.tryParse(distance);
    if (distance.isEmpty || distanceNum == null || distanceNum <= 0) {
      missing.add('Distance (must be > 0 km)');
    }
    return missing;
  }
}

/// Provider for create project form state
final createProjectFormProvider =
    StateNotifierProvider<CreateProjectFormNotifier, CreateProjectFormState>((
      ref,
    ) {
      return CreateProjectFormNotifier();
    });

class CreateProjectFormNotifier extends StateNotifier<CreateProjectFormState> {
  CreateProjectFormNotifier() : super(const CreateProjectFormState());

  void updateProjectName(String value) {
    state = state.copyWith(projectName: value);
  }

  void updateSource(String? value) {
    state = state.copyWith(source: value);
  }

  void updateStatus(ProjectStatus? value) {
    state = state.copyWith(status: value);
  }

  void updateLiveStage(LiveStage? value) {
    state = state.copyWith(liveStage: value);
  }

  void updateTenderers(List<String> value) {
    state = state.copyWith(tenderers: value);
  }

  void updateCategory(String? value) {
    state = state.copyWith(category: value);
  }

  void updateDepartment(String? value) {
    state = state.copyWith(department: value);
  }

  void updateEstimator(String? value) {
    state = state.copyWith(estimator: value);
  }

  void updateDueOn(DateTime? value) {
    state = state.copyWith(dueOn: value);
  }

  void updateAssignedOn(DateTime? value) {
    state = state.copyWith(assignedOn: value);
  }

  void updateScope(String value) {
    state = state.copyWith(scope: value);
  }

  void updateBuildingLabels(List<String> value) {
    state = state.copyWith(buildingLabels: value);
  }

  void updateContacts(String value) {
    state = state.copyWith(contacts: value);
  }

  void updateComments(String value) {
    state = state.copyWith(comments: value);
  }

  void updateState(String? value) {
    state = state.copyWith(state: value);
  }

  void updateAddress(String value, {double? lat, double? lng}) {
    state = state.copyWith(address: value, latitude: lat, longitude: lng);
  }

  void updateDistance(String value) {
    state = state.copyWith(distance: value);
  }

  void touchField(String fieldName) {
    state = state.copyWith(touchedFields: {...state.touchedFields, fieldName});
  }

  void reset() {
    state = const CreateProjectFormState();
  }
}
