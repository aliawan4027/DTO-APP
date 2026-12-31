import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/project.dart';
import '../providers/project_details_providers.dart';
import 'project_card_header.dart';
import 'project_card_body.dart';
import 'project_edit_panel.dart';
import 'project_comments_drawer.dart';
import 'project_revision_dialog.dart';

/// Project card for the details list.
/// Manages its own edit / drawer overlay state locally so the
/// list behind it never rebuilds when the drawer opens.
class ProjectCard extends ConsumerStatefulWidget {
  final Project project;
  final int index;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onOpenWorkspace;

  const ProjectCard({
    super.key,
    required this.project,
    required this.index,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onOpenWorkspace,
  });

  @override
  ConsumerState<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends ConsumerState<ProjectCard> {
  bool _editing = false;
  bool _drawerOpen = false;

  // Local copy so we can reflect saves without waiting for the stream
  late Project _localProject;

  @override
  void initState() {
    super.initState();
    _localProject = widget.project;
  }

  @override
  void didUpdateWidget(ProjectCard old) {
    super.didUpdateWidget(old);
    // Accept external updates (stream) unless currently editing
    if (!_editing) _localProject = widget.project;
  }

  void _openEdit() => setState(() => _editing = true);
  void _closeEdit() => setState(() => _editing = false);

  void _onSaved(Project updated) {
    setState(() {
      _localProject = updated;
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${updated.displayId}'),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openDrawer() => setState(() => _drawerOpen = true);
  void _closeDrawer() => setState(() => _drawerOpen = false);

  @override
  Widget build(BuildContext context) {
    final p = _localProject;
    final projectKey = p.projectKey ?? p.id;

    final commentCountAsync = ref.watch(
      projectCommentCountProvider(projectKey),
    );
    final commentCount = commentCountAsync.when(
      data: (c) => c,
      loading: () => 0,
      error: (e, s) => 0,
    );

    final card = Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Color(p.status.cardBackgroundColor),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Color(p.status.borderColor), width: 4),
      ),
      child: Column(
        children: [
          // ── Collapsed header (always visible) ──────────────
          ProjectCardHeader(
            project: p,
            index: widget.index,
            isExpanded: widget.isExpanded,
            isEditing: _editing,
            commentCount: commentCount,
            onToggleExpand: _editing ? () {} : widget.onToggleExpand,
            onOpenWorkspace: widget.onOpenWorkspace,
            onEdit: _editing ? _closeEdit : _openEdit,
            onViewRevisions: () => _openRevisions(context, p),
            onOpenDrawer: _openDrawer,
          ),

          // ── Expanded read-only body ──────────────────────────
          if (widget.isExpanded && !_editing) ProjectCardBody(project: p),

          // ── Inline edit panel ────────────────────────────────
          if (_editing)
            ProjectEditPanel(
              project: p,
              onCancel: _closeEdit,
              onSaved: _onSaved,
            ),
        ],
      ),
    );

    // Drawer is an overlay Stack so the list doesn't rebuild
    if (_drawerOpen) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          card,
          Positioned.fill(
            child: ProjectCommentsDrawer(project: p, onClose: _closeDrawer),
          ),
        ],
      );
    }

    return card;
  }

  void _openRevisions(BuildContext ctx, Project p) {
    showDialog<void>(
      context: ctx,
      builder: (_) => ProjectRevisionDialog(project: p),
    );
  }
}
