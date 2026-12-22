import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/repositories_provider.dart';
import '../../../data/services/address_search_service.dart';

/// Address autocomplete using Nominatim (Australia-only).
/// Selecting a suggestion fills lat/lng so the form knows a real address was chosen.
/// If the service is offline, manual text entry is allowed.
class AddressAutocompleteField extends ConsumerStatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final Function(AddressSuggestion) onSelected;
  final bool showError;

  const AddressAutocompleteField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onSelected,
    this.showError = false,
  });

  @override
  ConsumerState<AddressAutocompleteField> createState() =>
      _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState
    extends ConsumerState<AddressAutocompleteField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlay;
  List<AddressSuggestion> _suggestions = [];
  bool _loading = false;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.value;
    _focus.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(AddressAutocompleteField old) {
    super.didUpdateWidget(old);
    // Sync only if changed from outside and user isn't typing
    if (!_focus.hasFocus && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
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
    if (!_focus.hasFocus) {
      // Small delay so tap on suggestion registers before overlay closes
      Future.delayed(const Duration(milliseconds: 150), _removeOverlay);
    }
  }

  Future<void> _onChanged(String text) async {
    widget.onChanged(text);

    if (text.trim().length < 3) {
      _suggestions = [];
      _removeOverlay();
      return;
    }

    setState(() {
      _loading = true;
      _offline = false;
    });

    try {
      final service = ref.read(addressSearchServiceProvider);
      final results = await service.search(text);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _loading = false;
      });
      if (results.isNotEmpty) {
        _showOverlay();
      } else {
        _removeOverlay();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _offline = true;
      });
      _removeOverlay();
    }
  }

  void _selectSuggestion(AddressSuggestion s) {
    _controller.text = '${s.street}, ${s.suburb} ${s.state} ${s.postcode}';
    widget.onSelected(s);
    _removeOverlay();
    _focus.unfocus();
  }

  // ── overlay ────────────────────────────────────────────────────────────

  void _showOverlay() {
    _removeOverlay();
    final overlay = Overlay.of(context);
    _overlay = OverlayEntry(
      builder: (_) {
        return Positioned(
          width: _boxWidth(),
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 44),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              child: _DropdownList(
                suggestions: _suggestions,
                onSelect: _selectSuggestion,
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlay!);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  double _boxWidth() {
    final rb = context.findRenderObject() as RenderBox?;
    return rb?.size.width ?? 300;
  }

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final border = widget.showError ? AppColors.danger : AppColors.inputBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompositedTransformTarget(
          link: _layerLink,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: 'Start typing address...',
              hintStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
              suffixIcon: _loading
                  ? Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: widget.showError
                      ? AppColors.danger
                      : AppColors.focusBorder,
                  width: 2,
                ),
              ),
            ),
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
        ),
        if (_offline)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '⚠ Address service offline – manual entry allowed',
              style: TextStyle(fontSize: 12, color: AppColors.warning),
            ),
          ),
        if (widget.showError)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Required',
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

class _DropdownList extends StatelessWidget {
  final List<AddressSuggestion> suggestions;
  final ValueChanged<AddressSuggestion> onSelect;

  const _DropdownList({required this.suggestions, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 280),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: suggestions.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, i) {
          final s = suggestions[i];
          return InkWell(
            onTap: () => onSelect(s),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.street.isNotEmpty ? s.street : s.displayName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (s.suburb.isNotEmpty)
                    Text(
                      '${s.suburb}, ${s.state} ${s.postcode}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
