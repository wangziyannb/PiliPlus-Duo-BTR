import 'package:PiliPlus/models/common/enum_with_label.dart';

enum InlineClockMode implements EnumWithLabel {
  time('当前时间'),
  timeAndBattery('时间和电量'),
  off('关闭');

  @override
  final String label;
  const InlineClockMode(this.label);
}
