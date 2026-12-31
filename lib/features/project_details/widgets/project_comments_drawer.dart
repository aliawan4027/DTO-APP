import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/activity_log_provider.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../data/models/project.dart';
import '../../../data/models/activity_log.dart';
import '../providers/project_details_providers.dart';
import '../utils/formatting_utils.dart';

/// Right-side drawer: Updates | Activity Log
/// Opens as an overlay — does not rebuild the list behind it.
class ProjectCommentsDrawer extends ConsumerStatefulWidget {
  final Project project;
  final VoidCallback onClose;

  const ProjectCommentsDrawer({
    super.key,
    required this.project,
    required this.onClose,
  });

  @override
  ConsumerState<ProjectCommentsDrawer> createState() =>
      _ProjectCommentsDrawerState();
}

class _ProjectCommentsDrawerState extends ConsumerState<ProjectCommentsDrawer> {
  int _tab = 0; // 0=Updates, 1=Activity Log
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  String get _projectKey => widget.project.projectKey ?? widget.project.id;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final user = ref.read(effectiveCurrentUserProvider).value;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      await ref
          .read(commentRepositoryProvider)
          .addComment(
            projectKey: _projectKey,
            userUid: user.id,
            userName: user.fullName ?? user.username,
            text: text,
          );
      await ref
          .read(activityLogControllerProvider.notifier)
          .logAction(
            action: ActivityAction.commentAdded,
            description: 'Added project update: $text',
            projectKey: widget.project.projectKey,
            projectName: widget.project.name,
          );
      _controller.clear();
      // Scroll to bottom after send
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final drawerW = sw < 700 ? sw : 460.0;

    return Stack(
      children: [
        // Dim scrim
        GestureDetector(
          onTap: widget.onClose,
          child: Container(color: Colors.black.withValues(alpha: 0.35)),
        ),

        // Drawer panel
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: drawerW,
          child: KeyboardListener(
            focusNode: FocusNode(),
            onKeyEvent: (e) {
              if (e is KeyDownEvent &&
                  e.logicalKey == LogicalKeyboardKey.escape) {
                widget.onClose();
              }
            },
            child: Material(
              elevation: 8,
              color: AppColors.surface,
              child: Column(
                children: [
                  _buildHeader(),
                  _buildTabs(),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primaryBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.project.displayId,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.project.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                _statusChip(),
              ],
            ),
          ),
          IconButton(
            onPressed: widget.onClose,
            icon: const Icon(Icons.close, color: Colors.white, size: 22),
            tooltip: 'Close (Esc)',
          ),
        ],
      ),
    );
  }

  Widget _statusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Color(widget.project.status.borderColor).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Color(
            widget.project.status.borderColor,
          ).withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        widget.project.status.displayName,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ['Updates', 'Activity Log'];
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: List.generate(
          tabs.length,
          (i) => Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: _tab == i
                      ? Border(
                          bottom: BorderSide(
                            color: AppColors.primaryBlue,
                            width: 2,
                          ),
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: _tab == i ? FontWeight.w600 : FontWeight.w400,
                    color: _tab == i
                        ? AppColors.primaryBlue
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_tab) {
      case 0:
        return _buildUpdatesTab();
      case 1:
        return _buildActivityTab();
      default:
        return const SizedBox();
    }
  }

  // ── Updates tab ───────────────────────────────────────────────────────────

  Widget _buildUpdatesTab() {
    final key = _projectKey;
    final user = ref.watch(effectiveCurrentUserProvider).value;
    final commentsAsync = ref.watch(projectCommentsProvider(key));

    return Column(
      children: [
        Expanded(
          child: commentsAsync.when(
            data: (comments) {
              if (comments.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 48,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No updates yet',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Start the conversation below.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: comments.length,
                itemBuilder: (context, i) {
                  final c = comments[i];
                  final isMe = c.userUid == user?.id;
                  return _CommentBubble(
                    text: c.text,
                    sender: c.userName,
                    time: c.createdAt,
                    isOwn: isMe,
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),

        // Composer
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
            color: AppColors.surface,
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Write an update… (Ctrl+Enter to send)',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.inputBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.inputBorder,
                      ),
                    ),
                  ),
                  onSubmitted: (_) {},
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _sending ? null : _sendComment,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.all(10),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send, size: 20),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Activity tab ──────────────────────────────────────────────────────────

  Widget _buildActivityTab() {
    final key = _projectKey;
    final activityAsync = ref.watch(projectActivityProvider(key));

    return activityAsync.when(
      data: (entries) {
        if (entries.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history, size: 48, color: AppColors.textMuted),
                SizedBox(height: 12),
                Text(
                  'No activity yet',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            final changeLines =
                e.changes?.entries.map((change) {
                  final value = change.value;
                  if (value is Map) {
                    final before = value['before'] ?? value['old'] ?? '—';
                    final after = value['after'] ?? value['new'] ?? '—';
                    return '${change.key}: $before → $after';
                  }
                  return '${change.key}: $value';
                }).toList() ??
                const <String>[];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.primaryBlue.withValues(
                            alpha: 0.1,
                          ),
                          child: Text(
                            getInitials(e.userName),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            e.userName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          e.status ?? 'Success',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.action.displayName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      e.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (changeLines.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      for (final line in changeLines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            line,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      '${e.projectName ?? widget.project.name} • ${e.formattedDateTime}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

// ── Comment bubble ────────────────────────────────────────────────────────────

class _CommentBubble extends StatelessWidget {
  final String text;
  final String sender;
  final DateTime time;
  final bool isOwn;

  const _CommentBubble({
    required this.text,
    required this.sender,
    required this.time,
    required this.isOwn,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isOwn
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isOwn) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.15),
              child: Text(
                getInitials(sender),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isOwn
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isOwn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      sender,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isOwn
                        ? AppColors.primaryBlue
                        : AppColors.tableHeader,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(12),
                      topRight: const Radius.circular(12),
                      bottomLeft: Radius.circular(isOwn ? 12 : 2),
                      bottomRight: Radius.circular(isOwn ? 2 : 12),
                    ),
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 13,
                      color: isOwn ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                SafeTooltip(
                  message: formatDateTime(time),
                  child: Text(
                    formatRelativeTime(time),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isOwn) const SizedBox(width: 8),
        ],
      ),
    );
  }
}
