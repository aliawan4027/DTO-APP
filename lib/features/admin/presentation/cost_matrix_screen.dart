import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cost_matrix_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/page_heading.dart';
import '../../../core/widgets/sidebar_nav.dart';
import '../../../domain/steel/cost_matrix.dart';

class CostMatrixScreen extends ConsumerStatefulWidget {
  const CostMatrixScreen({super.key});

  @override
  ConsumerState<CostMatrixScreen> createState() => _CostMatrixScreenState();
}

class _CostMatrixScreenState extends ConsumerState<CostMatrixScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, ScrollController> _tableScrollControllers = {};
  bool _isEditing = false;
  bool _isSaving = false;
  bool _hasLoadedControllers = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final controller in _tableScrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _key(String rateKey, int row, String field) => '$rateKey:$row:$field';

  void _loadControllers(CostMatrix matrix) {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    for (final rateKey in CostMatrix.rateKeys) {
      for (var row = 0; row < matrix.bands.length; row++) {
        final band = matrix.bands[row];
        _controllers[_key(rateKey, row, 'local')] = TextEditingController(
          text: _number(band.localPrice(rateKey)),
        );
        _controllers[_key(rateKey, row, 'offshore')] = TextEditingController(
          text: _number(band.offshorePrice(rateKey)),
        );
      }
    }
    _hasLoadedControllers = true;
  }

  Future<void> _save(CostMatrix matrix) async {
    final bands = <CostMatrixBand>[];
    for (var row = 0; row < matrix.bands.length; row++) {
      final old = matrix.bands[row];
      final localPrices = <String, double>{};
      final offshorePrices = <String, double>{};
      for (final key in CostMatrix.rateKeys) {
        final local = double.tryParse(
          _controllers[_key(key, row, 'local')]!.text,
        );
        final offshore = double.tryParse(
          _controllers[_key(key, row, 'offshore')]!.text,
        );
        if (local == null || local < 0 || offshore == null || offshore < 0) {
          _showMessage(
            'Enter valid non-negative local and offshore prices for ${CostMatrix.rateLabels[key]} row ${row + 1}.',
          );
          return;
        }
        localPrices[key] = local;
        offshorePrices[key] = offshore;
      }
      bands.add(
        CostMatrixBand(
          fromTons: old.fromTons,
          toTons: old.toTons,
          category: old.category,
          tonnageBand: old.tonnageBand,
          matrixFactor: old.matrixFactor,
          localPrices: localPrices,
          offshorePrices: offshorePrices,
        ),
      );
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(costMatrixControllerProvider).save(CostMatrix(bands));
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isEditing = false;
        _hasLoadedControllers = false;
      });
      _showMessage(
        'Cost matrix saved. Net rates and Steel totals are updated.',
        success: true,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showMessage('Could not save cost matrix: $error');
      }
    }
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.success : AppColors.warning,
      ),
    );
  }

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _price(double value, String rateKey) {
    if (CostMatrix.percentageKeys.contains(rateKey)) {
      return '${value.toStringAsFixed(0)}%';
    }
    return '\$${value.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final matrixAsync = ref.watch(costMatrixProvider);
    return AppShell(
      sidebarItems: const [
        SidebarItem(label: 'Users', icon: Icons.people, route: '/admin'),
        SidebarItem(
          label: 'Steel Rate Card',
          icon: Icons.table_chart,
          route: '/admin/steel-rate-card',
        ),
        SidebarItem(
          label: 'Purlins Section Management',
          icon: Icons.view_column,
          route: '/admin/purlin-sections',
        ),
        SidebarItem(
          label: 'Cost Matrix',
          icon: Icons.price_change_outlined,
          route: '/admin/cost-matrix',
        ),
        SidebarItem(
          label: 'Settings',
          icon: Icons.settings,
          route: '/admin/settings',
        ),
      ],
      currentRoute: '/admin/cost-matrix',
      disableScroll: true,
      child: matrixAsync.when(
        data: (matrix) {
          if (!_hasLoadedControllers && !_isEditing) _loadControllers(matrix);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeading(
                eyebrow: 'ADMIN PORTAL',
                title: 'Cost Matrix',
                subtitle:
                    'Local prices, matrix profit and calculated net rates by tonnage band',
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    if (_isEditing)
                      OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => setState(() {
                                _isEditing = false;
                                _hasLoadedControllers = false;
                              }),
                        child: const Text('Cancel'),
                      ),
                    ElevatedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : _isEditing
                          ? () => _save(matrix)
                          : () => setState(() => _isEditing = true),
                      icon: Icon(
                        _isEditing ? Icons.save_outlined : Icons.edit_outlined,
                      ),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : _isEditing
                            ? 'Save Matrix'
                            : 'Edit Matrix',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 2, 24, 14),
                child: _matrixGuide(matrix),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  itemCount: CostMatrix.rateKeys.length,
                  itemBuilder: (context, index) {
                    final key = CostMatrix.rateKeys[index];
                    return _buildCostTypeTable(
                      matrix,
                      rateKey: key,
                      serial: index + 1,
                      initiallyExpanded: index == 0,
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('Unable to load cost matrix: $error')),
      ),
    );
  }

  Widget _matrixGuide(CostMatrix matrix) => Card(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 24,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How the matrix works',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  'Tonnage bands and matrix factors are fixed. Edit local and offshore prices. Net rate is calculated from local price × (1 + matrix factor); margin tables keep their percentage and have no net dollar rate.',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _summaryMetric('${CostMatrix.rateKeys.length}', 'Cost schedules'),
          _summaryMetric('${matrix.bands.length}', 'Tonnage bands'),
          _summaryMetric(
            '${CostMatrix.rateKeys.length * matrix.bands.length * 2}',
            'Editable prices',
          ),
        ],
      ),
    ),
  );

  Widget _summaryMetric(String value, String label) => Container(
    constraints: const BoxConstraints(minWidth: 118),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );

  Widget _buildCostTypeTable(
    CostMatrix matrix, {
    required String rateKey,
    required int serial,
    required bool initiallyExpanded,
  }) {
    final baseBand = matrix.bands.firstWhere(
      (band) => band.localPrice(rateKey) > 0,
      orElse: () => matrix.bands.first,
    );
    final basePrice = baseBand.localPrice(rateKey);
    final isPercent = CostMatrix.percentageKeys.contains(rateKey);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        shape: const Border(),
        collapsedShape: const Border(),
        initiallyExpanded: initiallyExpanded,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '$serial',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                CostMatrix.rateLabels[rateKey]!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (isPercent)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Chip(
                  label: Text('Percentage'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        subtitle: Text(
          'Base local price: ${_price(basePrice, rateKey)}  ·  ${matrix.bands.length} tonnage bands',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        children: [_buildMatrixTable(matrix, rateKey, serial, isPercent)],
      ),
    );
  }

  Widget _buildMatrixTable(
    CostMatrix matrix,
    String rateKey,
    int serial,
    bool isPercent,
  ) {
    final horizontalController = _tableScrollControllers.putIfAbsent(
      rateKey,
      ScrollController.new,
    );
    final columns = <DataColumn>[
      _headerColumn('Serial', 58),
      _headerColumn('Legend', 112),
      _headerColumn('Band', 76),
      _headerColumn('From (t)', 92),
      _headerColumn('To (t)', 92),
      _headerColumn('Local Price', 158),
      _headerColumn('Matrix', 88),
      _headerColumn('Net Rate', 158),
      _headerColumn('Offshore Price', 158),
      _headerColumn('Ref Value', 100),
    ];

    return Scrollbar(
      controller: horizontalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: horizontalController,
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 48,
          dataRowMinHeight: 42,
          dataRowMaxHeight: 48,
          horizontalMargin: 12,
          columnSpacing: 14,
          columns: columns,
          rows: [
            for (var row = 0; row < matrix.bands.length; row++)
              _matrixDataRow(matrix.bands, row, serial, rateKey, isPercent),
          ],
        ),
      ),
    );
  }

  DataColumn _headerColumn(String label, double width) => DataColumn(
    label: SizedBox(
      width: width,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );

  DataRow _matrixDataRow(
    List<CostMatrixBand> bands,
    int row,
    int serial,
    String rateKey,
    bool isPercent,
  ) {
    final band = bands[row];
    final isNewCategory = row == 0 || bands[row - 1].category != band.category;
    return DataRow(
      cells: [
        DataCell(_fixedText(row == 0 ? '$serial' : '', width: 40)),
        DataCell(_categoryCell(band.category, isNewCategory)),
        DataCell(_fixedText('${band.tonnageBand}', width: 76)),
        DataCell(_fixedText(_number(band.fromTons), width: 92)),
        DataCell(_fixedText(_number(band.toTons), width: 92)),
        DataCell(
          _priceInput(
            rateKey,
            row,
            'local',
            band.localPrice(rateKey),
            isPercent: isPercent,
          ),
        ),
        DataCell(_fixedText(band.matrixFactor.toStringAsFixed(2), width: 88)),
        DataCell(_netRateCell(band, rateKey, row)),
        DataCell(
          _priceInput(rateKey, row, 'offshore', band.offshorePrice(rateKey)),
        ),
        DataCell(_fixedText(band.matrixFactor.toStringAsFixed(2), width: 100)),
      ],
    );
  }

  Widget _categoryCell(String category, bool isNewCategory) => Container(
    width: 112,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: isNewCategory
          ? AppColors.primaryBlue.withValues(alpha: 0.10)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      isNewCategory ? category : '',
      style: TextStyle(
        fontWeight: isNewCategory ? FontWeight.w700 : FontWeight.normal,
      ),
    ),
  );

  Widget _netRateCell(CostMatrixBand band, String rateKey, int row) {
    final localController = _controllers[_key(rateKey, row, 'local')];
    final localPrice = _isEditing
        ? double.tryParse(localController?.text ?? '') ??
              band.localPrice(rateKey)
        : band.localPrice(rateKey);
    final netRate = CostMatrix.percentageKeys.contains(rateKey)
        ? 0.0
        : (localPrice * (1 + band.matrixFactor)).roundToDouble();
    return Container(
      width: 158,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        CostMatrix.percentageKeys.contains(rateKey)
            ? '\$0.00'
            : _price(netRate, rateKey),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _fixedText(String value, {required double width}) => SizedBox(
    width: width,
    child: Text(value, overflow: TextOverflow.ellipsis),
  );

  Widget _priceInput(
    String rateKey,
    int row,
    String field,
    double value, {
    bool isPercent = false,
  }) {
    final width = 158.0;
    if (!_isEditing) {
      return SizedBox(
        width: width,
        child: Text(
          field == 'offshore'
              ? '\$${value.toStringAsFixed(2)}'
              : _price(value, rateKey),
          textAlign: TextAlign.right,
        ),
      );
    }
    final controller = _controllers.putIfAbsent(
      _key(rateKey, row, field),
      () => TextEditingController(text: _number(value)),
    );
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        onChanged: (_) => setState(() {}),
        textAlign: TextAlign.right,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 8,
          ),
          prefixText: isPercent ? null : '\$',
          suffixText: isPercent ? '%' : null,
        ),
      ),
    );
  }
}
