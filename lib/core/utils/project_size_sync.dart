import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/project_provider.dart';
import '../../core/providers/projects_provider.dart';
import '../../core/providers/repositories_provider.dart';
import '../../core/providers/steel_providers.dart';
import '../../data/models/project.dart';
import '../../data/repositories/steel_repository.dart';
import '../../domain/steel/cost_matrix.dart';
import '../../domain/steel/steel_calculator.dart';
import '../../domain/steel/steel_rates.dart';
import '../../domain/steel/steel_row.dart';
import '../../domain/steel/steel_section.dart';

/// Recalculates a project's size from its saved steel tonnage rows.
///
/// Project size uses the same raw tonnage and fixed bands as the project
/// summary, then saves the selected band onto Project Details.
Future<ProjectSize?> syncProjectSizeFromSteelRows(
  WidgetRef ref, {
  required String projectKey,
  required String userUid,
}) async {
  try {
    final projectRepository = ref.read(projectRepositoryProvider);
    final project = await projectRepository.getProjectByKey(projectKey);
    if (project == null) return null;

    final sectionList =
        ref.read(steelSectionsProvider).valueOrNull ??
        await ref.read(steelSectionsProvider.future) ??
        const <SteelSection>[];
    final sections = {
      for (final section in sectionList) section.designation: section,
    };

    final repository = ref.read(steelRepositoryProvider);
    final rows = <SteelRow>[];
    SteelPageCursor? cursor;
    while (true) {
      final page = await repository.pageRows(
        projectKey: projectKey,
        cursor: cursor,
        limit: 500,
      );
      rows.addAll(page.rows);
      if (!page.hasMore || page.nextCursor == null) break;
      cursor = page.nextCursor;
    }

    final rates =
        ref.read(steelRatesProvider(projectKey)).valueOrNull ??
        await ref.read(steelRatesProvider(projectKey).future) ??
        const SteelRates();
    final projectRates = <String, double>{
      'weldAllowance': project.weldAllowanceMultiplier ?? 1.15,
      'massIncludingW': project.massIncludingWMultiplier ?? 1.15,
    };

    var totalMass = 0.0;
    for (final row in rows) {
      final designation = row.inputs[SteelRow.steelSection];
      final section = sections[designation];
      if (section == null) continue;
      final calculated = SteelCalculator.calculate(
        inputs: row.inputs,
        section: section,
        rates: rates,
        projectRates: projectRates,
      );
      if (calculated.mass is num) {
        totalMass += (calculated.mass as num).toDouble();
      }
    }

    final category = CostMatrix.defaults().bandFor(totalMass).category;
    final size = switch (category.toUpperCase()) {
      'V-LOW' => ProjectSize.veryLow,
      'LOW' => ProjectSize.low,
      'MEDIUM' => ProjectSize.medium,
      'LARGE' => ProjectSize.large,
      'SIGNIFICANT' => ProjectSize.significant,
      'BUMPER' => ProjectSize.bumper,
      _ => null,
    };
    if (size == null) return null;

    if (project.size != size) {
      await projectRepository.updateProjectWithVersion(
        before: project,
        after: project.copyWith(
          size: size,
          updatedAt: DateTime.now(),
          updatedBy: userUid,
        ),
        userUid: userUid,
      );
    }

    ref.invalidate(watchProjectsProvider);
    ref.invalidate(projectsListProvider);
    ref.invalidate(projectsStreamProvider);
    return size;
  } catch (error, stackTrace) {
    // Steel rows are already saved by the caller. A size sync issue should not
    // roll back or misreport that completed save.
    developer.log(
      'Could not sync project size for $projectKey: $error',
      name: 'project_size_sync',
      stackTrace: stackTrace,
    );
    return null;
  }
}
