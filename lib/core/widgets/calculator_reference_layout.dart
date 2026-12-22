import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Shared calculator workspace modeled after the compact tender layout.
///
/// The editor stays above the schedule and variable panels, while the live
/// summary remains in a dedicated right column on desktop layouts.
class CalculatorReferenceLayout extends StatelessWidget {
  final String quoteNumber;
  final Widget projectPicker;
  final Widget? headerActions;
  final Widget editor;
  final Widget memberSchedule;
  final Widget itemVariables;
  final Widget projectVariables;
  final Widget liveSummary;

  const CalculatorReferenceLayout({
    super.key,
    required this.quoteNumber,
    required this.projectPicker,
    this.headerActions,
    required this.editor,
    required this.memberSchedule,
    required this.itemVariables,
    required this.projectVariables,
    required this.liveSummary,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final padding = width < 720 ? 8.0 : 12.0;
        if (width >= 1180 && constraints.maxHeight.isFinite) {
          return _buildDesktop(context, width, constraints.maxHeight, padding);
        }

        final content = _buildStacked(context, width);

        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: content,
        );
      },
    );
  }

  Widget _buildDesktop(
    BuildContext context,
    double width,
    double height,
    double padding,
  ) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProjectHeader(context, width - 312),
                  const SizedBox(height: 10),
                  CalculatorReferencePanel(
                    title: 'ADD / EDIT MEMBER',
                    child: editor,
                  ),
                  const SizedBox(height: 10),
                  _buildDetailColumns(),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 276,
            child: Padding(
              padding: EdgeInsets.only(
                top: padding,
                right: padding,
                bottom: padding,
              ),
              child: liveSummary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStacked(BuildContext context, double width) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProjectHeader(context, width),
        const SizedBox(height: 10),
        CalculatorReferencePanel(title: 'ADD / EDIT MEMBER', child: editor),
        const SizedBox(height: 10),
        if (width >= 760)
          _buildDetailColumns()
        else ...[
          CalculatorReferencePanel(
            title: 'MEMBER SCHEDULE',
            child: memberSchedule,
          ),
          const SizedBox(height: 10),
          CalculatorReferencePanel(
            title: 'COST MATRIX RESULTS',
            child: itemVariables,
          ),
          const SizedBox(height: 10),
          CalculatorReferencePanel(
            title: 'PROJECT VARIABLES',
            child: projectVariables,
          ),
        ],
        const SizedBox(height: 10),
        liveSummary,
      ],
    );
  }

  Widget _buildDetailColumns() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: CalculatorReferencePanel(
            title: 'MEMBER SCHEDULE',
            child: memberSchedule,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: CalculatorReferencePanel(
            title: 'COST MATRIX RESULTS',
            child: itemVariables,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: CalculatorReferencePanel(
            title: 'PROJECT VARIABLES',
            child: projectVariables,
          ),
        ),
      ],
    );
  }

  Widget _buildProjectHeader(BuildContext context, double width) {
    final compact = width < 720;
    final nameField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Project Name:',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        projectPicker,
      ],
    );
    final quoteField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quote No.:',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Container(
          height: 42,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF233244)
                : Colors.white,
            border: Border.all(color: AppColors.inputBorder),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            quoteNumber.isEmpty ? '—' : quoteNumber,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF233244)
            : const Color(0xFFF6F7F9),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [nameField, const SizedBox(height: 8), quoteField],
            )
          else
            Row(
              children: [
                Expanded(child: nameField),
                const SizedBox(width: 14),
                SizedBox(width: 190, child: quoteField),
              ],
            ),
          if (headerActions != null) ...[
            const SizedBox(height: 8),
            headerActions!,
          ],
        ],
      ),
    );
  }
}

/// Black, compact section header and pale body used across calculator panels.
class CalculatorReferencePanel extends StatelessWidget {
  final String title;
  final Widget child;

  const CalculatorReferencePanel({
    super.key,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1A2332) : const Color(0xFFF0F1F4),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: const Color(0xFF1A1B1E),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: .25,
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(7), child: child),
        ],
      ),
    );
  }
}
