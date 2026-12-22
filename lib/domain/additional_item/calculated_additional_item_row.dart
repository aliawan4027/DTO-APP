import 'package:equatable/equatable.dart';

class CalculatedAdditionalItemRow extends Equatable {
  final double? qty;
  final double? rate;
  final double? cost;

  const CalculatedAdditionalItemRow({this.qty, this.rate, this.cost});

  @override
  List<Object?> get props => [qty, rate, cost];
}
