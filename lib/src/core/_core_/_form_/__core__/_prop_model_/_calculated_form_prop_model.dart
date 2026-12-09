part of '../../../core.dart';

class CalculatedFormPropModel<V> extends FormPropModel<V> {
  final V Function() calculate;

  CalculatedFormPropModel({
    required super.propName,
    super.patchPropName,
    required this.calculate,
  });
}
