import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/tenderer_labels_provider.dart';

/// Multi-select tenderers field:
/// ONE border containing chips + inline text field.
/// A dropdown overlay appears below while typing.
class TenderersField extends ConsumerStatefulWidget {
  final List<String> selectedTenderers;
  final ValueChanged<List<String>> onChanged;
  final VoidCallback onEditLabels;
  final bool showError;

  const TenderersField({
    super.key,
    required this.selectedTenderers,
    required this.onChanged,
    required this.onEditLabels,
    this.showError = false,
  });

  @override
  ConsumerState<TenderersField> createState() => _TenderersFieldState();
}

class _TenderersFieldState extends ConsumerState<TenderersField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlay;
  List<String> _filtered = [];
  List<String> _allLabels = [];

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _removeOverlay();
    _controller.dispose();
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      _updateFiltered();
      _showOverlay();
    } else {
      Future.delayed(const Duration(milliseconds: 150), _removeOverlay);
    }
  }

  void _updateFiltered([String? text]) {
    final q = (text ?? _controller.text).trim().toLowerCase();
    if (q.isEmpty) {
      _filtered = _allLabels
          .where((l) => !widget.selectedTenderers.contains(l))
          .toList();
    } else {
      _filtered = _allLabels
          .where(
            (l) =>
                !widget.selectedTenderers.contains(l) &&
                l.toLowerCase().contains(q),
          )
          .toList();
    }
    _overlay?.markNeedsBuild();
  }

  void _select(String label) {
    widget.onChanged([...widget.selectedTenderers, label]);
    _controller.clear();
    _updateFiltered('');
    _focus.requestFocus();
  }

  void _remove(String label) {
    widget.onChanged(
      widget.selectedTenderers.where((t) => t != label).toList(),
    );
  }

  Future<void> _createNew() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final ctrl = ref.read(tendererLabelsControllerProvider);
    final exists = await ctrl.labelExists(text);
    if (!exists) await ctrl.addLabel(text);
    _select(text);
  }

  // ── overlay ────────────────────────────────────────────────────────

  void _showOverlay() {
    _removeOverlay();
    _overlay = OverlayEntry(
      builder: (_) {
        return Positioned(
          width: _boxWidth(),
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, _currentBoxHeight()),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              child: _buildDropdown(),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_overlay!);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  double _boxWidth() {
    final rb = context.findRenderObject() as RenderBox?;
    return rb?.size.width ?? 300;
  }

  double _currentBoxHeight() {
    final rb = context.findRenderObject() as RenderBox?;
    return rb?.size.height ?? 48;
  }

  Widget _buildDropdown() {
    final showCreate =
        _controller.text.trim().isNotEmpty &&
        !_allLabels.contains(_controller.text.trim());

    if (_filtered.isEmpty && !showCreate) {
      return Container(
        padding: const EdgeInsets.all(14),
        child: const Text(
          'No tenderers found',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 240),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          if (showCreate)
            _item(
              icon: Icons.add_circle_outline,
              label: 'Create "${_controller.text.trim()}"',
              color: AppColors.primaryBlue,
              onTap: _createNew,
            ),
          ..._filtered.map((l) => _item(label: l, onTap: () => _select(l))),
        ],
      ),
    );
  }

  Widget _item({
    IconData? icon,
    required String label,
    Color? color,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // ── build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final labelsAsync = ref.watch(tendererLabelsStreamProvider);

    return labelsAsync.when(
      data: (labels) {
        _allLabels = labels;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompositedTransformTarget(
              link: _layerLink,
              child: GestureDetector(
                onTap: () => _focus.requestFocus(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: widget.showError
                          ? AppColors.danger
                          : AppColors.inputBorder,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.inputBackground,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Existing chips
                      ...widget.selectedTenderers.map(
                        (t) => _Chip(label: t, onRemove: () => _remove(t)),
                      ),
                      // Inline text input
                      IntrinsicWidth(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          decoration: InputDecoration(
                            hintText: widget.selectedTenderers.isEmpty
                                ? 'Create or find labels'
                                : 'Add another tender',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 2,
                            ),
                            isCollapsed: true,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (v) {
                            _updateFiltered(v);
                            _showOverlay();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: widget.onEditLabels,
              child: Text(
                'Edit labels',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primaryBlue,
                ),
              ),
            ),
            if (widget.showError)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Required',
                  style: TextStyle(fontSize: 12, color: AppColors.danger),
                ),
              ),
          ],
        );
      },
      loading: () => const SizedBox(
        height: 44,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, st) => const Text(
        'Error loading tenderers',
        style: TextStyle(color: AppColors.danger),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _Chip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Icons.close, size: 15, color: AppColors.primaryBlue),
          ),
        ],
      ),
    );
  }
}
