import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/project_summary_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/project.dart';
import '../utils/project_commercial_values.dart';
import '../utils/status_tint.dart';

/// Collapsed header for every project card.
/// Grid columns are consistent across all cards so they align visually.
class ProjectCardHeader extends ConsumerWidget {
  final Project project;
  final int index;
  final bool isExpanded;
  final bool isEditing;
  final int commentCount;
  final VoidCallback onToggleExpand;
  final VoidCallback onEdit;
  final VoidCallback onViewRevisions;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenWorkspace;

  const ProjectCardHeader({
    super.key,
    required this.project,
    required this.index,
    required this.isExpanded,
    this.isEditing = false,
    required this.commentCount,
    required this.onToggleExpand,
    required this.onEdit,
    required this.onViewRevisions,
    required this.onOpenDrawer,
    required this.onOpenWorkspace,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sw = MediaQuery.of(context).size.width;
    final tint = StatusTint.of(project.status);
    final fontSize = Responsive.tableCellFont(sw);
    final key = project.projectKey;
    final summary = key == null
        ? null
        : ref
              .watch(
                projectSummaryProvider(ProjectSummaryParams(projectKey: key)),
              )
              .valueOrNull;
    final localPrice = ProjectCommercialValues.fromSummary(
      summary,
      project.tenderSummaryInputs,
    )?.localPrice;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggleExpand,
        hoverColor: tint.hoverBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: sw < 1100 ? 14 : 18,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: tint.headerBg,
            borderRadius: (isExpanded || isEditing)
                ? BorderRadius.zero
                : const BorderRadius.vertical(bottom: Radius.circular(10)),
          ),
          child: Responsive.isCompact(sw)
              ? _CompactRow(
                  project: project,
                  localPrice: localPrice,
                  index: index,
                  isExpanded: isExpanded,
                  isEditing: isEditing,
                  commentCount: commentCount,
                  tint: tint,
                  fontSize: fontSize,
                  onEdit: onEdit,
                  onRevisions: onViewRevisions,
                  onDrawer: onOpenDrawer,
                  onOpenWorkspace: onOpenWorkspace,
                )
              : _FullRow(
                  project: project,
                  localPrice: localPrice,
                  index: index,
                  isExpanded: isExpanded,
                  isEditing: isEditing,
                  commentCount: commentCount,
                  tint: tint,
                  fontSize: fontSize,
                  onEdit: onEdit,
                  onRevisions: onViewRevisions,
                  onDrawer: onOpenDrawer,
                  onOpenWorkspace: onOpenWorkspace,
                ),
        ),
      ),
    );
  }
}

// ── Full-width row (≥ 1100 px) ────────────────────────────────────────────

class _FullRow extends StatelessWidget {
  final Project project;
  final double? localPrice;
  final int index;
  final bool isExpanded;
  final bool isEditing;
  final int commentCount;
  final StatusTint tint;
  final double fontSize;
  final VoidCallback onEdit;
  final VoidCallback onRevisions;
  final VoidCallback onDrawer;
  final VoidCallback onOpenWorkspace;

  const _FullRow({
    required this.project,
    required this.localPrice,
    required this.index,
    required this.isExpanded,
    required this.isEditing,
    required this.commentCount,
    required this.tint,
    required this.fontSize,
    required this.onEdit,
    required this.onRevisions,
    required this.onDrawer,
    required this.onOpenWorkspace,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Badge ─────────────────────────────────────────────
        _Badge(index: index, color: tint.base, fontSize: fontSize),
        const SizedBox(width: 14),

        // ── ID + status chip ───────────────────────────────────
        SizedBox(
          width: 148,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SafeTooltip(
                message: project.displayId,
                child: Text(
                  project.displayId,
                  style: TextStyle(
                    fontSize: fontSize + 1,
                    fontWeight: FontWeight.w700,
                    color: tint.base,
                    letterSpacing: 0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 3),
              _StatusChip(
                status: project.status,
                tint: tint,
                fontSize: fontSize - 2,
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),

        // ── Project Name ───────────────────────────────────────
        Expanded(
          flex: 4,
          child: SafeTooltip(
            message: project.name,
            child: Text(
              project.name,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 10),

        // ── Size chip ──────────────────────────────────────────
        SizedBox(
          width: 94,
          child: _SizeChip(size: project.size, fontSize: fontSize - 2),
        ),
        const SizedBox(width: 10),

        // ── Estimator ──────────────────────────────────────────
        Expanded(
          flex: 2,
          child: Text(
            project.estimator,
            style: TextStyle(
              fontSize: fontSize - 1,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),

        // ── Local Price ────────────────────────────────────────
        SizedBox(
          width: 110,
          child: Text(
            formatCommercialCurrency(localPrice),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: tint.base,
            ),
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),

        // ── Actions ────────────────────────────────────────────
        _Actions(
          isExpanded: isExpanded,
          isEditing: isEditing,
          commentCount: commentCount,
          tint: tint,
          fontSize: fontSize,
          onEdit: onEdit,
          onRevisions: onRevisions,
          onDrawer: onDrawer,
          onOpenWorkspace: onOpenWorkspace,
        ),
      ],
    );
  }
}

// ── Compact row (< 1100 px) ───────────────────────────────────────────────

class _CompactRow extends StatelessWidget {
  final Project project;
  final double? localPrice;
  final int index;
  final bool isExpanded;
  final bool isEditing;
  final int commentCount;
  final StatusTint tint;
  final double fontSize;
  final VoidCallback onEdit;
  final VoidCallback onRevisions;
  final VoidCallback onDrawer;
  final VoidCallback onOpenWorkspace;

  const _CompactRow({
    required this.project,
    required this.localPrice,
    required this.index,
    required this.isExpanded,
    required this.isEditing,
    required this.commentCount,
    required this.tint,
    required this.fontSize,
    required this.onEdit,
    required this.onRevisions,
    required this.onDrawer,
    required this.onOpenWorkspace,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _Badge(index: index, color: tint.base, fontSize: fontSize),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    project.displayId,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: tint.base,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _StatusChip(
                    status: project.status,
                    tint: tint,
                    fontSize: fontSize - 2,
                  ),
                ],
              ),
            ),
            _Actions(
              isExpanded: isExpanded,
              isEditing: isEditing,
              commentCount: commentCount,
              tint: tint,
              fontSize: fontSize,
              onEdit: onEdit,
              onRevisions: onRevisions,
              onDrawer: onDrawer,
              onOpenWorkspace: onOpenWorkspace,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          project.name,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            _SizeChip(size: project.size, fontSize: fontSize - 2),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                project.estimator,
                style: TextStyle(
                  fontSize: fontSize - 1,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              formatCommercialCurrency(localPrice),
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: tint.base,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Small reusable sub-widgets ────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final int index;
  final Color color;
  final double fontSize;

  const _Badge({
    required this.index,
    required this.color,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Text(
        '${index + 1}',
        style: TextStyle(
          fontSize: fontSize - 1,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ProjectStatus status;
  final StatusTint tint;
  final double fontSize;

  const _StatusChip({
    required this.status,
    required this.tint,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: tint.chipDecoration(),
      child: Text(status.displayName, style: tint.chipTextStyle(fontSize)),
    );
  }
}

class _SizeChip extends StatelessWidget {
  final ProjectSize? size;
  final double fontSize;

  const _SizeChip({this.size, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    if (size == null) {
      return Text(
        'No size',
        style: TextStyle(
          fontSize: fontSize,
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    final s = size!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Color(s.chipColor),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        s.displayName,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: s.needsDarkText ? Colors.black87 : Colors.white,
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final bool isExpanded;
  final bool isEditing;
  final int commentCount;
  final StatusTint tint;
  final double fontSize;
  final VoidCallback onEdit;
  final VoidCallback onRevisions;
  final VoidCallback onDrawer;
  final VoidCallback onOpenWorkspace;

  const _Actions({
    required this.isExpanded,
    required this.isEditing,
    required this.commentCount,
    required this.tint,
    required this.fontSize,
    required this.onEdit,
    required this.onRevisions,
    required this.onDrawer,
    required this.onOpenWorkspace,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _headerIconBtn(
          icon: Icons.play_circle_outline,
          tooltip: 'Open project workspace',
          onTap: onOpenWorkspace,
          color: tint.base,
        ),
        // Comment icon + live badge
        Stack(
          clipBehavior: Clip.none,
          children: [
            _headerIconBtn(
              icon: Icons.chat_bubble_outline,
              tooltip: 'Updates / Comments',
              onTap: onDrawer,
            ),
            if (commentCount > 0)
              Positioned(
                right: -3,
                top: -3,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 15,
                    minHeight: 15,
                  ),
                  child: Text(
                    commentCount > 9 ? '9+' : '$commentCount',
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        _headerIconBtn(
          icon: isEditing ? Icons.edit_off_outlined : Icons.edit_outlined,
          tooltip: isEditing ? 'Close edit' : 'Edit',
          onTap: onEdit,
          color: isEditing ? AppColors.warning : null,
        ),
        TextButton(
          onPressed: onRevisions,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Rev',
            style: TextStyle(
              fontSize: fontSize - 2,
              color: tint.base,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: tint.base,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          isExpanded ? Icons.expand_less : Icons.expand_more,
          size: 22,
          color: AppColors.textSecondary,
        ),
      ],
    );
  }

  Widget _headerIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? color,
  }) {
    return SafeTooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 18, color: color ?? AppColors.textSecondary),
        ),
      ),
    );
  }
}
