import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/providers/project_summary_provider.dart';
import '../../../core/providers/cost_matrix_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/project.dart';
import '../utils/formatting_utils.dart';
import '../utils/status_tint.dart';

/// Expanded read-only body of a project card.
/// Seven sections in a responsive Wrap; inside each section fields flow
/// in 1 or 2 columns depending on field count.
class ProjectCardBody extends ConsumerWidget {
  final Project project;

  const ProjectCardBody({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sw = MediaQuery.of(context).size.width;
    final tint = StatusTint.of(project.status);
    final cellFont = Responsive.tableCellFont(sw);
    final sectionMinW = sw < 1366 ? 240.0 : 270.0;
    final projectKey = project.projectKey;
    final summary = projectKey == null
        ? null
        : ref
              .watch(
                projectSummaryProvider(
                  ProjectSummaryParams(projectKey: projectKey),
                ),
              )
              .valueOrNull;
    final matrix = ref.watch(costMatrixProvider).valueOrNull;
    final band = matrix?.bandFor(summary?.steelMass ?? 0);
    final ratePerTon = summary != null && summary.steelMass > 0
        ? summary.steelTotal / summary.steelMass
        : project.ratePerTon;

    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      child: Container(
        decoration: BoxDecoration(
          color: tint.cardBg,
          border: Border(top: BorderSide(color: tint.borderColor, width: 1)),
          boxShadow: [
            BoxShadow(
              color: tint.shadowColor,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.all(sw < 1366 ? 16 : 20),
        child: Wrap(
          spacing: sw < 1366 ? 14 : 18,
          runSpacing: sw < 1366 ? 14 : 18,
          children: [
            _SectionCard(
              title: 'PROJECT DETAILS',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _projectFields(project),
            ),
            _SectionCard(
              title: 'TEAM',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _teamFields(project),
            ),
            _SectionCard(
              title: 'COMMERCIAL',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _commercialFields(
                localPrice: band?.localPrice('hrsRate') ?? project.localPrice,
                osPrice: band?.offshorePrice('hrsRate') ?? project.osPrice,
                hrs: band?.netRate('hrsRate') ?? project.hrs,
                ratePerTon: ratePerTon,
              ),
            ),
            _SectionCard(
              title: 'DATES',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _dateFields(project),
            ),
            _SectionCard(
              title: 'SCOPE',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _scopeFields(project),
            ),
            _SectionCard(
              title: 'LOCATION',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _locationFields(project),
            ),
            _SectionCard(
              title: 'RFI',
              tint: tint,
              cellFont: cellFont,
              minWidth: sectionMinW,
              fields: _rfiFields(project),
            ),
          ],
        ),
      ),
    );
  }

  // ── Field lists ──────────────────────────────────────────────────────────

  List<_FieldDef> _projectFields(Project p) => [
    _fd('Project Name', p.name, fullWidth: true),
    _fd('Project ID', p.displayId),
    _fd('Status', p.status.displayName),
    if (p.status == ProjectStatus.live)
      _fd('Live Stage', p.liveStage?.displayName),
    if (p.status == ProjectStatus.rfq) _fd('RFQ Category', p.rfqCategory),
    _fd('Size', p.size?.displayName),
    _fd('Source', p.source.isNotEmpty ? p.source : null),
    _fd('PW Status', p.pwStatus),
    _fd('Cat', p.category.isNotEmpty ? p.category : null),
    _fd('Dept', p.department.isNotEmpty ? p.department : null),
    _fd(
      'Tenders',
      p.tenderers.isEmpty ? null : p.tenderers.join(', '),
      fullWidth: true,
    ),
  ];

  List<_FieldDef> _teamFields(Project p) => [
    _fd('Estimator', p.estimator.isNotEmpty ? p.estimator : null),
    _fd('1st Reviewer', p.reviewer1),
    _fd('2nd Reviewer', p.reviewer2),
  ];

  List<_FieldDef> _commercialFields({
    required double? localPrice,
    required double? osPrice,
    required double? hrs,
    required double? ratePerTon,
  }) => [
    _fd('Local Price', formatCurrency(localPrice)),
    _fd('OS Price', formatCurrency(osPrice)),
    _fd('HRS', formatCurrency(hrs)),
    _fd('CRS', null),
    _fd('Rate Per Ton', formatCurrency(ratePerTon)),
  ];

  List<_FieldDef> _dateFields(Project p) => [
    _fd('Assigned On', formatDate(p.assignedOn)),
    _fd('Due On', formatDate(p.dueOn)),
    _fd('Submitted On', formatDate(p.submittedOn)),
    _fd('Completed On', formatDate(p.completedOn)),
    _fd('Award Date', formatDate(p.awardDate)),
  ];

  List<_FieldDef> _scopeFields(Project p) => [
    _fd('Scope of Work', p.scope.isEmpty ? null : p.scope, fullWidth: true),
    _fd('Based On', p.basedOn, fullWidth: true),
    _fd('Comments', p.comments.isEmpty ? null : p.comments, fullWidth: true),
    _FieldDef(
      label: 'Contacts',
      value: null,
      contacts: p.contacts,
      fullWidth: true,
    ),
  ];

  List<_FieldDef> _locationFields(Project p) => [
    _fd('State', p.state.isNotEmpty ? p.state : null),
    _fd('Distance', '${p.distanceKm.toStringAsFixed(1)} km'),
    _fd('Address', p.address.isEmpty ? null : p.address, fullWidth: true),
  ];

  List<_FieldDef> _rfiFields(Project p) {
    final rfi = p.rfi ?? RfiData.empty();
    return [
      _rfifd('RFI Received', rfi.rfiReceived),
      _rfifd('RFI In Process', rfi.rfiInProcess),
      _rfifd('Stage 1 Rev', rfi.stage1Rev),
      _rfifd('Stage 2 Rev', rfi.stage2Rev),
      _rfifd('Rev by Unit 3', rfi.revByUnit3),
      _rfifd('JK to Dispatch', rfi.jkToDispatch),
    ];
  }

  _FieldDef _fd(String label, String? value, {bool fullWidth = false}) =>
      _FieldDef(
        label: label,
        value: value?.isEmpty == true ? null : value,
        fullWidth: fullWidth,
      );

  _FieldDef _rfifd(String label, RfiMilestone m) =>
      _FieldDef(label: label, value: null, rfiMilestone: m);
}

// ── Data classes ──────────────────────────────────────────────────────────

class _FieldDef {
  final String label;
  final String? value;
  final RfiMilestone? rfiMilestone;
  final List<String>? contacts; // clickable contact chips
  final bool fullWidth;

  const _FieldDef({
    required this.label,
    this.value,
    this.rfiMilestone,
    this.contacts,
    this.fullWidth = false,
  });
}

// ── Section card ──────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final StatusTint tint;
  final double cellFont;
  final double minWidth;
  final List<_FieldDef> fields;

  const _SectionCard({
    required this.title,
    required this.tint,
    required this.cellFont,
    required this.minWidth,
    required this.fields,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    // 2-column grid inside section when >4 fields and wide enough
    final use2Col = fields.length > 4 && sw >= 1366;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        maxWidth: sw < 1366 ? 400 : 500,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tint.borderColor, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Section title
            Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: tint.leftBarColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: cellFont - 2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Fields
            if (use2Col)
              _TwoColFields(fields: fields, tint: tint, cellFont: cellFont)
            else
              _OneColFields(fields: fields, tint: tint, cellFont: cellFont),
          ],
        ),
      ),
    );
  }
}

// ── One-column field layout ───────────────────────────────────────────────

class _OneColFields extends StatelessWidget {
  final List<_FieldDef> fields;
  final StatusTint tint;
  final double cellFont;

  const _OneColFields({
    required this.fields,
    required this.tint,
    required this.cellFont,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: fields
          .map((f) => _FieldTile(def: f, tint: tint, cellFont: cellFont))
          .toList(),
    );
  }
}

// ── Two-column field layout (Wrap) ────────────────────────────────────────

class _TwoColFields extends StatelessWidget {
  final List<_FieldDef> fields;
  final StatusTint tint;
  final double cellFont;

  const _TwoColFields({
    required this.fields,
    required this.tint,
    required this.cellFont,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 0,
      children: fields.map((f) {
        final tile = _FieldTile(def: f, tint: tint, cellFont: cellFont);
        if (f.fullWidth) {
          return SizedBox(width: double.infinity, child: tile);
        }
        return SizedBox(width: 160, child: tile);
      }).toList(),
    );
  }
}

// ── Individual field tile ─────────────────────────────────────────────────

class _FieldTile extends StatelessWidget {
  final _FieldDef def;
  final StatusTint tint;
  final double cellFont;

  const _FieldTile({
    required this.def,
    required this.tint,
    required this.cellFont,
  });

  @override
  Widget build(BuildContext context) {
    if (def.rfiMilestone != null) {
      return _RfiTile(
        label: def.label,
        milestone: def.rfiMilestone!,
        tint: tint,
        cellFont: cellFont,
      );
    }

    if (def.contacts != null) {
      return _ContactsTile(
        label: def.label,
        contacts: def.contacts!,
        tint: tint,
        cellFont: cellFont,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            def.label,
            style: TextStyle(
              fontSize: cellFont - 3,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: tint.fieldBoxDecoration(),
            child: Text(
              def.value ?? '-',
              style: TextStyle(
                fontSize: cellFont - 1,
                fontWeight: FontWeight.w600,
                color: def.value == null
                    ? AppColors.textMuted
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Clickable contacts tile ───────────────────────────────────────────────

class _ContactsTile extends StatelessWidget {
  final String label;
  final List<String> contacts;
  final StatusTint tint;
  final double cellFont;

  const _ContactsTile({
    required this.label,
    required this.contacts,
    required this.tint,
    required this.cellFont,
  });

  bool _isEmail(String s) => s.contains('@');

  Future<void> _launch(BuildContext context, String contact) async {
    final c = contact.trim();
    Uri? uri;
    if (_isEmail(c)) {
      uri = Uri(
        scheme: 'mailto',
        path: c,
        queryParameters: {'subject': 'Follow up'},
      );
    } else {
      // Strip non-digits for WhatsApp — use international format
      final digits = c.replaceAll(RegExp(r'[^0-9]'), '');
      uri = Uri.parse('https://wa.me/$digits');
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $c'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _launchDial(BuildContext context, String contact) async {
    final c = contact.trim();
    // Strip non-digits and create tel: URI for dialing
    final digits = c.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('tel:$digits');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not dial $c'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: cellFont - 3,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: tint.fieldBoxDecoration(),
            child: contacts.isEmpty
                ? Text(
                    '-',
                    style: TextStyle(
                      fontSize: cellFont - 1,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: contacts.expand((c) {
                      final isEmail = _isEmail(c);

                      if (isEmail) {
                        // Email chip (blue)
                        return [
                          Tooltip(
                            message: 'Open in Outlook',
                            child: InkWell(
                              onTap: () => _launch(context, c),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.primaryBlue.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.email_outlined,
                                      size: 13,
                                      color: AppColors.primaryBlue,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      c.trim(),
                                      style: TextStyle(
                                        fontSize: cellFont - 2,
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ];
                      } else {
                        // Phone number - show TWO chips: WhatsApp (green) + Dial (black)
                        return [
                          // WhatsApp chip (green)
                          Tooltip(
                            message: 'Open in WhatsApp',
                            child: InkWell(
                              onTap: () => _launch(context, c),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF25D366,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF25D366,
                                    ).withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.chat_outlined,
                                      size: 13,
                                      color: const Color(0xFF25D366),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      c.trim(),
                                      style: TextStyle(
                                        fontSize: cellFont - 2,
                                        color: const Color(0xFF25D366),
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: const Color(
                                          0xFF25D366,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Dial chip (black)
                          Tooltip(
                            message: 'Dial in WebX',
                            child: InkWell(
                              onTap: () => _launchDial(context, c),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.phone_outlined,
                                      size: 13,
                                      color: Colors.black,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      c.trim(),
                                      style: TextStyle(
                                        fontSize: cellFont - 2,
                                        color: Colors.black,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ];
                      }
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── RFI milestone tile ────────────────────────────────────────────────────

class _RfiTile extends StatelessWidget {
  final String label;
  final RfiMilestone milestone;
  final StatusTint tint;
  final double cellFont;

  const _RfiTile({
    required this.label,
    required this.milestone,
    required this.tint,
    required this.cellFont,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _rfiColor(milestone.status);
    final dateStr = formatDate(milestone.date);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: cellFont - 3,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: tint.fieldBoxDecoration(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    milestone.status.displayName,
                    style: TextStyle(
                      fontSize: cellFont - 3,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                if (dateStr != '-') ...[
                  const SizedBox(width: 8),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: cellFont - 3,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _rfiColor(RfiStatus s) {
    switch (s) {
      case RfiStatus.completed:
        return AppColors.success;
      case RfiStatus.inProgress:
        return AppColors.statusLive;
      case RfiStatus.na:
        return AppColors.textMuted;
      case RfiStatus.notStarted:
        return AppColors.textSecondary;
    }
  }
}
