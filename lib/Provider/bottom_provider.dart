import 'package:flutter_riverpod/legacy.dart';
import 'package:kitty_cash/util/enum.dart';

final bottomTabProvider = StateProvider<BottomTab>((ref) {
  return BottomTab.home;
});
