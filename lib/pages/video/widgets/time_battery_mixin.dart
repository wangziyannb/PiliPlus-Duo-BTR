/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async' show Timer, StreamSubscription;

import 'package:PiliPlus/common/widgets/marquee.dart' show ContextSingleTicker;
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/inline_clock_mode.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

mixin ToolbarAnimMixin<T extends StatefulWidget> on TimeBatteryMixin<T> {
  AnimationController get toolbarAnimCtr;
  StreamSubscription? _controlsListener;

  void _onControlChanged(bool val) {
    final visible = val && !plPlayerController.controlsLock.rawValue;

    _provider
      ?..startIfNeeded()
      ..muted = !visible;

    _syncClock();
    if (visible) {
      toolbarAnimCtr.forward();
    } else {
      toolbarAnimCtr.reverse();
    }
  }

  @override
  void initState() {
    super.initState();
    _controlsListener = plPlayerController.showControls.listen(
      _onControlChanged,
    );
  }

  @override
  void dispose() {
    _controlsListener?.cancel();
    _controlsListener = null;
    super.dispose();
  }
}

mixin TimeBatteryMixin<T extends StatefulWidget> on State<T> {
  PlPlayerController get plPlayerController;
  ContextSingleTicker? _provider;
  ContextSingleTicker get effectiveProvider =>
      _provider ??= ContextSingleTicker(
        context,
        autoStart: () =>
            plPlayerController.showControls.rawValue &&
            !plPlayerController.controlsLock.rawValue,
      );

  bool get isPortrait;
  bool get isFullScreen;
  bool get horizontalScreen;

  late final AppLifecycleListener _lifecycle;
  Timer? _clock;
  final _now = Rx<DateTime>(DateTime.now());

  static final _format = DateFormat('HH:mm');
  static final _format12 = DateFormat('h:mm a', 'en_US');

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncClock());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _provider?.cancel();
    _stopClock();
    EasyThrottle.cancel('getBatteryLevel$hashCode');
    super.dispose();
  }

  void _startClock() {
    if (!_showCurrTime) return;
    _clock?.cancel();
    final now = DateTime.now();
    _now.value = now;
    final elapsed = Duration(
      seconds: now.second,
      milliseconds: now.millisecond,
      microseconds: now.microsecond,
    );
    _clock = Timer(const Duration(minutes: 1) - elapsed, _startClock);
  }

  void _stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  bool _showCurrTime = false;
  InlineClockMode? _inlineMode;
  bool get showInlineClock => _showCurrTime && _inlineMode != null;

  void showCurrTimeIfNeeded(bool isFullScreen, {InlineClockMode? inlineMode}) {
    final previous = _inlineMode;
    _inlineMode = isFullScreen ? null : inlineMode;
    _showCurrTime = _inlineMode == null
        ? !isPortrait && (isFullScreen || !horizontalScreen)
        : _inlineMode != .off;
    _syncClock(modeChanged: previous != _inlineMode);
  }

  // 开合或退出全屏时，控制栏可能已经可见，没有新的点击事件。
  void _syncClock({bool modeChanged = false}) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_showCurrTime ||
        lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.detached ||
        !plPlayerController.showControls.rawValue ||
        plPlayerController.controlsLock.rawValue) {
      _stopClock();
    } else if (_clock == null || modeChanged) {
      _startClock();
      _getBatteryLevelIfNeeded();
    }
  }

  late final _battery = Battery();
  late final RxnInt _batteryLevel = RxnInt();
  bool get _showBatteryLevel => _inlineMode == null
      ? Pref.showBatteryLevel
      : _inlineMode == .timeAndBattery;
  void _getBatteryLevelIfNeeded() {
    if (!_showCurrTime || !_showBatteryLevel) return;
    EasyThrottle.throttle(
      'getBatteryLevel$hashCode',
      const Duration(seconds: 30),
      () async {
        try {
          final level = await _battery.batteryLevel;
          if (mounted && level >= 0 && level <= 100) {
            _batteryLevel.value = level;
          }
        } catch (_) {}
      },
    );
  }

  List<Widget> get timeBatteryWidgets {
    if (_showCurrTime) {
      final compact = _inlineMode != null;
      final format = compact && !MediaQuery.alwaysUse24HourFormatOf(context)
          ? _format12
          : _format;
      final style = compact
          ? const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black54, blurRadius: 2)],
            )
          : const TextStyle(color: Colors.white, fontSize: 13);
      return [
        if (_showBatteryLevel)
          Obx(() {
            final batteryLevel = _batteryLevel.value;
            if (batteryLevel == null) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: EdgeInsets.only(right: compact ? 4 : 10),
              child: Text(
                '$batteryLevel%',
                style: style,
              ),
            );
          }),
        Obx(
          () {
            final time = format.format(_now.value);
            return Text(
              time,
              semanticsLabel: '当前时间 $time',
              maxLines: 1,
              style: style.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            );
          },
        ),
      ];
    }
    return const [];
  }
}
