import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/shared_sidebar_items.dart';
import '../../../core/providers/projects_provider.dart';
import '../../../core/providers/dashboard_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/project.dart';
import '../utils/dashboard_data.dart';
import '../widgets/status_filter_chip.dart';
import '../widgets/kpi_card.dart';
import '../widgets/size_table.dart';
import '../widgets/size_bar_chart.dart';
import '../widgets/size_donut_chart.dart';

class UserDashboardScreen extends ConsumerWidget {
  const UserDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsListProvider);
    final activeStatus = ref.watch(activeStatusFilterProvider);
    final sortOption = ref.watch(activeSortOptionProvider);

    return AppShell(
      sidebarItems: appSidebarItems,
      currentRoute: '/dashboard',
      disableScroll: true,
      child: projectsAsync.when(
        data: (projects) => _DashboardBody(
          data: DashboardData(projects),
          activeStatus: activeStatus,
          sortOption: sortOption,
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// ── Dashboard body ─────────────────────────────────────────────────────────

class _DashboardBody extends ConsumerWidget {
  final DashboardData data;
  final ProjectStatus? activeStatus;
  final SortOption sortOption;

  const _DashboardBody({
    required this.data,
    required this.activeStatus,
    required this.sortOption,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sw = MediaQuery.of(context).size.width;
    final gap = Responsive.cardGap(sw);
    final p = Responsive.padding(sw);

    return LayoutBuilder(
      builder: (context, bc) {
        // Minimum width to prevent extreme compression
        final minWidth = 900.0;
        final useScroll = bc.maxWidth < minWidth;

        final mainContent = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── header + KPI ──────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PRECISE WAY ENGINEERING',
                        style: AppTheme.eyebrow.copyWith(
                          fontSize: Responsive.fontSize(
                            AppTheme.eyebrow.fontSize ?? 11,
                            sw,
                          ),
                        ),
                      ),
                      SizedBox(height: Responsive.scale(4, sw)),
                      Text(
                        'All Tenders Summary',
                        style: AppTheme.heading2.copyWith(
                          fontSize: Responsive.fontSize(22, sw),
                        ),
                      ),
                      SizedBox(height: Responsive.scale(2, sw)),
                      Text(
                        'Live tender pipeline and size-wise summary',
                        style: AppTheme.bodySmall.copyWith(
                          fontSize: Responsive.fontSize(
                            AppTheme.bodySmall.fontSize ?? 12,
                            sw,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: Responsive.scale(16, sw)),
                SizedBox(
                  width: Responsive.scale(220, sw),
                  child: KpiCard(
                    totalQuotes: data.allProjects.length,
                    successful: data.getStatusCount(ProjectStatus.successful),
                    unsuccessful: data.getStatusCount(
                      ProjectStatus.unsuccessful,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: gap * 0.75),

            // ── chips + sort + refresh ────────────────────────────
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        StatusFilterChip(
                          label: 'All',
                          count: data.allProjects.length,
                          isActive: activeStatus == null,
                          onTap: () =>
                              ref
                                      .read(activeStatusFilterProvider.notifier)
                                      .state =
                                  null,
                        ),
                        ...ProjectStatus.values.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: StatusFilterChip(
                              label: s.displayName,
                              count: data.getStatusCount(s),
                              isActive: activeStatus == s,
                              onTap: () =>
                                  ref
                                          .read(
                                            activeStatusFilterProvider.notifier,
                                          )
                                          .state =
                                      s,
                              dotColor: StatusFilterChip.getStatusColor(s),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // ── Refresh button ─────────────────────────────────
                Tooltip(
                  message: 'Refresh all data',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(8),
                      color: AppColors.surface,
                    ),
                    child: InkWell(
                      onTap: () {
                        // ignore: unused_result
                        ref.refresh(projectsListProvider);
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.refresh,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: gap * 0.75),

            // ── content (varies by size) ─────────────────────────
            if (!useScroll)
              Expanded(
                child: activeStatus == null
                    ? _AllView(
                        data: data,
                        sortOption: sortOption,
                        gap: gap,
                        availableHeight: bc.maxHeight,
                      )
                    : activeStatus == ProjectStatus.live
                    ? _LiveView(data: data, sortOption: sortOption, gap: gap)
                    : activeStatus == ProjectStatus.rfq
                    ? _RfqView(data: data, sortOption: sortOption, gap: gap)
                    : _StatusView(
                        data: data,
                        status: activeStatus!,
                        sortOption: sortOption,
                        gap: gap,
                      ),
              )
            else
              SizedBox(
                height: 800,
                child: activeStatus == null
                    ? _AllView(
                        data: data,
                        sortOption: sortOption,
                        gap: gap,
                        availableHeight: 800,
                      )
                    : activeStatus == ProjectStatus.live
                    ? _LiveView(data: data, sortOption: sortOption, gap: gap)
                    : activeStatus == ProjectStatus.rfq
                    ? _RfqView(data: data, sortOption: sortOption, gap: gap)
                    : _StatusView(
                        data: data,
                        status: activeStatus!,
                        sortOption: sortOption,
                        gap: gap,
                      ),
              ),
          ],
        );

        // Wrap in scrollables for small screens
        if (useScroll) {
          return SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: minWidth,
                child: Padding(padding: EdgeInsets.all(p), child: mainContent),
              ),
            ),
          );
        }

        // Large screen - normal layout
        return Padding(padding: EdgeInsets.all(p), child: mainContent);
      },
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────────────────

/// Build the size-data map for SizeTable from a status/size count map.
Map<ProjectSize, List<int>> _singleColData(Map<ProjectSize, int> sizeCounts) {
  final m = <ProjectSize, List<int>>{};
  for (final s in ProjectSize.values) {
    m[s] = [sizeCounts[s] ?? 0];
  }
  return m;
}

List<int> _singleTotals(Map<ProjectSize, int> sizeCounts) => [
  sizeCounts.values.fold(0, (a, b) => a + b),
];

// ── All view ───────────────────────────────────────────────────────────────

class _AllView extends StatelessWidget {
  final DashboardData data;
  final SortOption sortOption;
  final double gap;
  final double availableHeight;

  const _AllView({
    required this.data,
    required this.sortOption,
    required this.gap,
    required this.availableHeight,
  });

  @override
  Widget build(BuildContext context) {
    final openSizeMap = data.getStatusSizeCounts(ProjectStatus.open);
    final sortedOpenSizes = data.getSortedSizeData(openSizeMap, sortOption);
    // Convert back to ordered map respecting sort
    final openSizes = Map.fromEntries(sortedOpenSizes);

    // ── Live table: PROJECT SIZE | FRESH | INITIAL CE | ... | BAFO
    final stageCounts = data.getLiveStageCounts();
    final liveSizeMap = Map<ProjectSize, int>.fromEntries(
      ProjectSize.values.map(
        (s) => MapEntry(
          s,
          LiveStage.values.fold<int>(
            0,
            (sum, st) => sum + (stageCounts[s]?[st] ?? 0),
          ),
        ),
      ),
    );
    final sortedLiveSizes = data.getSortedSizeData(liveSizeMap, sortOption);

    final liveDataUnsorted = <ProjectSize, List<int>>{};
    for (final s in ProjectSize.values) {
      liveDataUnsorted[s] = LiveStage.values
          .map((st) => stageCounts[s]?[st] ?? 0)
          .toList();
    }
    // Reorder based on sorted sizes
    final liveData = <ProjectSize, List<int>>{};
    for (final entry in sortedLiveSizes) {
      liveData[entry.key] = liveDataUnsorted[entry.key] ?? [];
    }
    final liveTotals = List.generate(
      LiveStage.values.length,
      (i) => sortedLiveSizes.fold<int>(
        0,
        (sum, e) => sum + (liveData[e.key]?[i] ?? 0),
      ),
    );

    // ── All Summary: PROJECT SIZE | OPEN | LIVE | SUCC | UNSUCC | PTR | HOLD | RFQ
    final bySize = data.getAllStatusesBySize();
    final summaryStatuses = [
      ProjectStatus.open,
      ProjectStatus.live,
      ProjectStatus.successful,
      ProjectStatus.unsuccessful,
      ProjectStatus.postTenderRevision,
      ProjectStatus.onHold,
      ProjectStatus.rfq,
    ];

    final summarySizeMap = Map<ProjectSize, int>.fromEntries(
      ProjectSize.values.map(
        (s) => MapEntry(
          s,
          summaryStatuses.fold<int>(
            0,
            (sum, st) => sum + (bySize[s]?[st] ?? 0),
          ),
        ),
      ),
    );
    final sortedSummarySizes = data.getSortedSizeData(
      summarySizeMap,
      sortOption,
    );

    final summaryDataUnsorted = <ProjectSize, List<int>>{};
    for (final s in ProjectSize.values) {
      summaryDataUnsorted[s] = summaryStatuses
          .map((st) => bySize[s]?[st] ?? 0)
          .toList();
    }
    // Reorder based on sorted sizes
    final summaryData = <ProjectSize, List<int>>{};
    for (final entry in sortedSummarySizes) {
      summaryData[entry.key] = summaryDataUnsorted[entry.key] ?? [];
    }
    final summaryTotals = List.generate(
      summaryStatuses.length,
      (i) => sortedSummarySizes.fold<int>(
        0,
        (sum, e) => sum + (summaryData[e.key]?[i] ?? 0),
      ),
    );

    return Column(
      children: [
        // ── top 3 cards ────────────────────────────────────────
        Expanded(
          flex: 5,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // OPEN (size | count)
              Expanded(
                flex: 2,
                child: SizeTable(
                  title: 'OPEN',
                  columns: const ['COUNT'],
                  data: _singleColData(openSizes),
                  totals: _singleTotals(openSizes),
                  sizeOrder: sortedOpenSizes.map((e) => e.key).toList(),
                ),
              ),
              SizedBox(width: gap),
              // LIVE (size | fresh | initial ce | ...)
              Expanded(
                flex: 5,
                child: SizeTable(
                  title: 'LIVE',
                  columns: const [
                    'FRESH',
                    'INIT CE',
                    'DWG WAIT',
                    'DWG RCV',
                    'U/PROC',
                    'FIRM UP',
                    'BAFO',
                  ],
                  data: liveData,
                  totals: liveTotals,
                  sizeOrder: sortedLiveSizes.map((e) => e.key).toList(),
                ),
              ),
              SizedBox(width: gap),
              // ALL TENDERS SUMMARY
              Expanded(
                flex: 7,
                child: SizeTable(
                  title: 'ALL TENDERS SUMMARY',
                  columns: const [
                    'OPEN',
                    'LIVE',
                    'SUCC',
                    'UNSUCC',
                    'PTR',
                    'HOLD',
                    'RFQ',
                  ],
                  data: summaryData,
                  totals: summaryTotals,
                  sizeOrder: sortedSummarySizes.map((e) => e.key).toList(),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: gap),

        // ── RFQ section ─────────────────────────────────────────
        Expanded(
          flex: 4,
          child: _RfqSection(data: data, sortOption: sortOption, gap: gap),
        ),
      ],
    );
  }
}

// ── RFQ Section ────────────────────────────────────────────────────────────

class _RfqSection extends StatelessWidget {
  final DashboardData data;
  final SortOption sortOption;
  final double gap;

  const _RfqSection({
    required this.data,
    required this.sortOption,
    required this.gap,
  });

  @override
  Widget build(BuildContext context) {
    final rfqSizes = data.getStatusSizeCounts(ProjectStatus.rfq);
    final sorted = data.getSortedSizeData(rfqSizes, sortOption);

    // RFI data — 6 columns, all zeros
    final rfiData = <ProjectSize, List<int>>{
      for (final s in ProjectSize.values) s: [0, 0, 0, 0, 0, 0],
    };
    final rfiTotals = List.filled(6, 0);

    return Container(
      decoration: AppTheme.cardDecoration,
      padding: EdgeInsets.all(gap * 0.75),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Purple section heading
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.statusRfq.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'RFQ / Under Process',
              style: AppTheme.heading4.copyWith(fontSize: 13),
            ),
          ),
          SizedBox(height: gap * 0.6),

          // 3 sub-tables
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Open
                Expanded(
                  flex: 2,
                  child: _subTable(
                    'Open',
                    SizeTable(
                      title: 'Open',
                      columns: const ['COUNT'],
                      data: _singleColData(rfqSizes),
                      totals: _singleTotals(rfqSizes),
                      hideTitle: true,
                      sizeOrder: sorted.map((e) => e.key).toList(),
                    ),
                  ),
                ),
                SizedBox(width: gap),
                // RFIs
                Expanded(
                  flex: 5,
                  child: _subTable(
                    'RFIs',
                    SizeTable(
                      title: 'RFIs',
                      columns: const [
                        'RFI RCV',
                        'IN PROC',
                        'STG 1',
                        'STG 2',
                        'UNIT 3',
                        'JK DISP',
                      ],
                      data: rfiData,
                      totals: rfiTotals,
                      hideTitle: true,
                      sizeOrder: sorted.map((e) => e.key).toList(),
                    ),
                  ),
                ),
                SizedBox(width: gap),
                // Live
                Expanded(
                  flex: 2,
                  child: _subTable(
                    'Live',
                    SizeTable(
                      title: 'Live',
                      columns: const ['COUNT'],
                      data: _singleColData(rfqSizes),
                      totals: _singleTotals(rfqSizes),
                      hideTitle: true,
                      sizeOrder: sorted.map((e) => e.key).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subTable(String title, Widget table) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.statusRfq.withValues(alpha: 0.1),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.statusRfq,
          ),
        ),
      ),
      Expanded(child: table),
    ],
  );
}

// ── Status view ────────────────────────────────────────────────────────────

class _StatusView extends StatelessWidget {
  final DashboardData data;
  final ProjectStatus status;
  final SortOption sortOption;
  final double gap;

  const _StatusView({
    required this.data,
    required this.status,
    required this.sortOption,
    required this.gap,
  });

  @override
  Widget build(BuildContext context) {
    final sizes = data.getStatusSizeCounts(status);
    final total = data.getTotal(sizes);
    final sorted = data.getSortedSizeData(sizes, sortOption);
    final tableData = _singleColData(sizes);

    return Column(
      children: [
        Expanded(
          flex: 4,
          child: SizeTable(
            title: status.displayName.toUpperCase(),
            columns: const ['COUNT'],
            data: tableData,
            totals: [total],
            sizeOrder: sorted.map((e) => e.key).toList(),
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          flex: 5,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SizeBarChart(
                  title: '${status.displayName} by size',
                  sizeData: sorted,
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: SizeDonutChart(
                  title: 'Share by size',
                  sizeData: sorted,
                  total: total,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Live view ──────────────────────────────────────────────────────────────

class _LiveView extends StatelessWidget {
  final DashboardData data;
  final SortOption sortOption;
  final double gap;

  const _LiveView({
    required this.data,
    required this.sortOption,
    required this.gap,
  });

  @override
  Widget build(BuildContext context) {
    final liveSizes = data.getStatusSizeCounts(ProjectStatus.live);
    final total = data.getTotal(liveSizes);
    final sorted = data.getSortedSizeData(liveSizes, sortOption);
    final stageCounts = data.getLiveStageCounts();

    final liveDataUnsorted = <ProjectSize, List<int>>{};
    for (final s in ProjectSize.values) {
      liveDataUnsorted[s] = LiveStage.values
          .map((st) => stageCounts[s]?[st] ?? 0)
          .toList();
    }

    // Reorder based on sorted sizes
    final liveData = <ProjectSize, List<int>>{};
    for (final entry in sorted) {
      liveData[entry.key] = liveDataUnsorted[entry.key] ?? [];
    }

    final liveTotals = List.generate(
      LiveStage.values.length,
      (i) => sorted.fold(0, (sum, e) => sum + (liveData[e.key]?[i] ?? 0)),
    );

    return Column(
      children: [
        Expanded(
          flex: 4,
          child: SizeTable(
            title: 'LIVE',
            columns: const [
              'FRESH',
              'INIT CE',
              'DWG WAIT',
              'DWG RCV',
              'U/PROC',
              'FIRM UP',
              'BAFO',
            ],
            data: liveData,
            totals: liveTotals,
            sizeOrder: sorted.map((e) => e.key).toList(),
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          flex: 5,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SizeBarChart(title: 'Live by size', sizeData: sorted),
              ),
              SizedBox(width: gap),
              Expanded(
                child: SizeDonutChart(
                  title: 'Share by size',
                  sizeData: sorted,
                  total: total,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── RFQ view ───────────────────────────────────────────────────────────────

class _RfqView extends StatelessWidget {
  final DashboardData data;
  final SortOption sortOption;
  final double gap;

  const _RfqView({
    required this.data,
    required this.sortOption,
    required this.gap,
  });

  @override
  Widget build(BuildContext context) {
    final rfqSizes = data.getStatusSizeCounts(ProjectStatus.rfq);
    final total = data.getTotal(rfqSizes);
    final sorted = data.getSortedSizeData(rfqSizes, sortOption);

    return Column(
      children: [
        Expanded(
          flex: 5,
          child: _RfqSection(data: data, sortOption: sortOption, gap: gap),
        ),
        SizedBox(height: gap),
        Expanded(
          flex: 4,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SizeBarChart(title: 'RFQ by size', sizeData: sorted),
              ),
              SizedBox(width: gap),
              Expanded(
                child: SizeDonutChart(
                  title: 'Share by size',
                  sizeData: sorted,
                  total: total,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
