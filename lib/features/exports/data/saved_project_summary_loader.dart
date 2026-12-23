import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/project_summary_provider.dart';
import '../../../domain/steel/project_summary_calculator.dart';

/// Wait for the same saved calculation used by the Project Cost Summary page.
Future<ProjectSummary> loadSavedProjectSummary(
  WidgetRef ref,
  String key,
) async {
  final result = Completer<ProjectSummary>();
  final subscription = ref.listenManual(
    projectSummaryProvider(ProjectSummaryParams(projectKey: key)),
    (previous, next) {
      if (result.isCompleted || next.isLoading) return;
      if (next.hasError) {
        result.completeError(
          next.error!,
          next.stackTrace ?? StackTrace.current,
        );
      } else if (next.valueOrNull != null) {
        result.complete(next.valueOrNull!);
      }
    },
    fireImmediately: true,
  );
  try {
    return await result.future;
  } finally {
    subscription.close();
  }
}
