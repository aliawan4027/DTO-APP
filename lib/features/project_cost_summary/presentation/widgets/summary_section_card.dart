import 'package:flutter/material.dart';
import 'package:pw_tender_application/core/widgets/safe_tooltip.dart';

import '../../../../core/theme/app_colors.dart';

class SummaryColors {
  static Color get steel => AppColors.primaryBlue;
  static const purlins = Color(0xFF8BC34A);
  static const additional = Color(0xFFFFC107);
  static const extra = Color(0xFF9C27B0);
  static const total = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
  );

  static Color forSection(String title) {
    if (title.contains('Hot Rolled') || title.contains('Steel Fabrication'))
      return steel;
    if (title.contains('Cold Rolled')) return purlins;
    if (title.contains('Drafting') || title.contains('Indirect Costs'))
      return extra;
    return additional;
  }

  static Color foreground(Color color) =>
      color == purlins || color == additional ? Colors.black87 : Colors.white;
}

class SummarySectionCard extends StatefulWidget {
  final bool initiallyExpanded;
  final String title;
  final int count;
  final String subtotal;
  final Widget child;
  const SummarySectionCard({
    super.key,
    this.initiallyExpanded = false,
    required this.title,
    required this.count,
    required this.subtotal,
    required this.child,
  });

  @override
  State<SummarySectionCard> createState() => _SummarySectionCardState();
}

class _SummarySectionCardState extends State<SummarySectionCard> {
  late bool expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final color = SummaryColors.forSection(widget.title);
    final foreground = SummaryColors.foreground(color);
    final icon = widget.title.contains('Hot Rolled')
        ? Icons.precision_manufacturing_outlined
        : widget.title.contains('Cold Rolled')
        ? Icons.view_column_outlined
        : widget.title.contains('Drafting')
        ? Icons.receipt_long_outlined
        : widget.title.contains('Installation')
        ? Icons.construction_outlined
        : Icons.add_circle_outline;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: color,
            child: InkWell(
              onTap: () => setState(() => expanded = !expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 38),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: 17, color: foreground),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SafeTooltip(
                        message: '${widget.count} lines',
                        child: Text(
                          '${widget.count}',
                          style: TextStyle(color: foreground, fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 7),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 94),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.subtotal,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Icon(
                        expanded ? Icons.expand_less : Icons.expand_more,
                        color: foreground,
                        size: 17,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(padding: const EdgeInsets.all(8), child: widget.child),
        ],
      ),
    );
  }
}
