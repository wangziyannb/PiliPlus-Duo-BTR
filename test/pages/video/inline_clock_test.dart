import 'dart:io';

import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
import 'package:PiliPlus/pages/video/widgets/header_layout.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/inline_clock_mode.dart';
import 'package:PiliPlus/plugin/pl_player/widgets/app_bar_ani.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

class _Player extends Fake implements PlPlayerController {
  @override
  final showControls = true.obs;
  @override
  final controlsLock = false.obs;
  @override
  final isFullScreen = false.obs;
  @override
  final isAlwaysOnTop = false.obs;
  @override
  final enableShowDanmaku = true.obs;
  @override
  bool isDesktopPip = false;
  @override
  bool get enableBlock => false;
  @override
  bool get showFSActionItem => false;
}

class _Video extends Fake implements VideoDetailController {
  _Video(this.toolbarAnimCtr);
  @override
  final AnimationController toolbarAnimCtr;
  @override
  VoidCallback? onShowSettingSheet;
  @override
  bool isFileSource = false;
  @override
  bool get isUgc => true;
  @override
  bool horizontalScreen = true;
}

class _Intro extends Fake implements UgcIntroController {
  @override
  final onStart = InternalFinalCallback<void>(callback: () {});
  @override
  final onDelete = InternalFinalCallback<void>(callback: () {});
  @override
  final videoDetail = VideoDetailData(title: '日落', videos: 1).obs;
  @override
  bool get isShowOnlineTotal => false;
}

void main() {
  const tag = 'clock-test';
  const battery = MethodChannel('dev.fluttercommunity.plus/battery');
  late Directory dir;
  late _Player player;
  late _Video video;
  late AnimationController animation;
  late int batteryReads;
  final clock = find.byWidgetPredicate(
    (w) => w is Text && (w.semanticsLabel?.startsWith('当前时间 ') ?? false),
  );

  final home = find.byTooltip('返回主页');

  void expectInlinePosition(WidgetTester tester) {
    final rect = tester.getRect(clock);
    final homeRect = tester.getRect(home);
    expect(tester.widget<Text>(clock).style!.fontSize, 11);
    expect(rect.center.dy, closeTo(homeRect.center.dy, 0.01));
    expect(rect.left, greaterThan(homeRect.right));
    expect(rect.right, lessThan(tester.getRect(find.byTooltip('听音频')).left));
    final bar = tester.getRect(find.byType(HeaderLayout));
    expect(bar.height, 34);
    expect(
      tester.getRect(find.byTooltip('更多设置')).right,
      closeTo(bar.right, 0.01),
    );
    for (final button in find.byType(IconButton).evaluate()) {
      final buttonRect = tester.getRect(find.byWidget(button.widget));
      expect(rect.overlaps(buttonRect), isFalse);
      expect(bar.contains(buttonRect.center), isTrue);
    }
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('inline-clock');
    Hive.init(dir.path);
    GStorage.setting = await Hive.openBox<dynamic>('setting');
  });
  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  setUp(() async {
    await GStorage.setting.clear();
    player = _Player();
    animation = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 100),
      value: 1,
    );
    video = _Video(animation);
    Get.put<UgcIntroController>(_Intro(), tag: tag);
    batteryReads = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(battery, (call) async {
          batteryReads++;
          return 73;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(battery, null);
    animation.dispose();
    Get.reset();
  });

  Widget page({
    bool portrait = true,
    bool hidden = true,
    bool use24h = true,
    double width = 420,
    double sideInset = 0,
  }) => MaterialApp(
    home: Material(
      child: Align(
        alignment: Alignment.topCenter,
        child: MediaQuery(
          data: MediaQueryData(
            // 分栏时播放器可比整块横屏窄，方向由整块屏幕决定。
            size: portrait ? Size(width, width + 200) : const Size(890, 626),
            alwaysUse24HourFormat: use24h,
            viewPadding: EdgeInsets.only(right: sideInset),
          ),
          child: SizedBox(
            width: width,
            child: ClipRect(
              child: AppBarAni(
                toolbarAnimCtr: animation,
                isTop: true,
                removeSafeArea: false,
                child: HeaderControl(
                  hidesSystemClock: hidden,
                  controller: player,
                  videoDetailCtr: video,
                  heroTag: tag,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('no stored preference and a fold with controls already open', (
    tester,
  ) async {
    expect(Pref.inlineClockMode, InlineClockMode.time);
    await tester.pumpWidget(page(hidden: false));
    expect(clock, findsNothing);
    for (final (width, portrait, inset) in [
      (466.0, true, 88.0),
      (420.0, true, 84.0),
      (626.0, true, 0.0),
      (465.0, false, 0.0),
      (320.0, true, 0.0),
    ]) {
      await tester.pumpWidget(
        page(
          width: width,
          portrait: portrait,
          sideInset: inset,
        ),
      );
      expect(clock, findsOneWidget);
      expect(tester.widget<Text>(clock).data, matches(RegExp(r'^\d\d:\d\d$')));
      expectInlinePosition(tester);
      final rect = tester.getRect(clock);
      final bar = tester.getRect(find.byType(HeaderLayout));
      expect(bar.contains(rect.center), isTrue);
      expect(rect.right, lessThanOrEqualTo(bar.right));
      expect(tester.takeException(), isNull);
    }
    expect(batteryReads, 0);
    await tester.pumpWidget(page(hidden: false));
    expect(clock, findsNothing);
  });

  testWidgets('time format and visibility follow the existing top controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(page(width: 1000, use24h: false));
    expect(
      tester.widget<Text>(clock).data,
      matches(RegExp(r'^\d{1,2}:\d\d [AP]M$')),
    );
    expectInlinePosition(tester);
    expect(
      tester.getRect(clock).left - tester.getRect(home).right,
      lessThan(10),
    );
    final frame = tester.getRect(find.byType(AppBarAni));
    player.showControls.value = false;
    await tester.pumpAndSettle();
    expect(frame.overlaps(tester.getRect(clock)), isFalse);
    player.showControls.value = true;
    await tester.pumpAndSettle();
    expect(frame.contains(tester.getCenter(clock)), isTrue);
    await tester.pumpWidget(page(width: 780));
    expect(tester.widget<Text>(clock).data, matches(RegExp(r'^\d\d:\d\d$')));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inline modes are independent of the fullscreen battery switch', (
    tester,
  ) async {
    await tester.runAsync(
      () => GStorage.setting.putAll({
        SettingBoxKey.inlineClockMode: InlineClockMode.timeAndBattery.name,
        SettingBoxKey.showBatteryLevel: false,
      }),
    );
    await tester.pumpWidget(page(width: 320));
    await tester.pump();
    expect(clock, findsOneWidget);
    expect(find.text('73%'), findsOneWidget);
    expect(batteryReads, 1);
    expectInlinePosition(tester);
    expect(
      tester.getRect(find.text('73%')).left,
      greaterThan(tester.getRect(home).right),
    );
    expect(
      tester.getRect(clock).overlaps(tester.getRect(find.text('73%'))),
      isFalse,
    );
    player.isFullScreen.value = true;
    await tester.pumpWidget(page(width: 780, portrait: false));
    expect(clock, findsOneWidget);
    expect(find.text('73%'), findsNothing);
    expect(tester.widget<Text>(clock).style!.fontSize, 13);
    await tester.pumpWidget(page());
    expect(clock, findsNothing);
    player.isFullScreen.value = false;
    await tester.pumpWidget(page());
    expect(clock, findsOneWidget);
    expect(find.text('73%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('off also suppresses the legacy inline landscape clock', (
    tester,
  ) async {
    await tester.runAsync(
      () => GStorage.setting.put(SettingBoxKey.inlineClockMode, 'off'),
    );
    video.horizontalScreen = false;
    await tester.pumpWidget(page(width: 780, portrait: false));
    expect(clock, findsNothing);
    player.isFullScreen.value = true;
    await tester.pumpWidget(page(width: 780, portrait: false));
    expect(clock, findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('locked or hidden controls do not poll the battery', (
    tester,
  ) async {
    await tester.runAsync(
      () => GStorage.setting.put(
        SettingBoxKey.inlineClockMode,
        InlineClockMode.timeAndBattery.name,
      ),
    );
    player.controlsLock.value = true;
    animation.value = 0;
    await tester.pumpWidget(page());
    expect(batteryReads, 0);
    player.showControls.value = false;
    player.controlsLock.value = false;
    await tester.pumpWidget(page(portrait: false));
    expect(batteryReads, 0);
    player.showControls.value = true;
    animation.value = 1;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(batteryReads, 1);
    expect(find.text('73%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a paused player starts reading the battery only on return', (
    tester,
  ) async {
    await tester.runAsync(
      () => GStorage.setting.put(
        SettingBoxKey.inlineClockMode,
        InlineClockMode.timeAndBattery.name,
      ),
    );
    final changeState = tester.binding.handleAppLifecycleStateChanged;
    changeState(AppLifecycleState.inactive);
    changeState(AppLifecycleState.hidden);
    changeState(AppLifecycleState.paused);
    try {
      await tester.pumpWidget(page());
      expect(batteryReads, 0);
    } finally {
      changeState(AppLifecycleState.hidden);
      changeState(AppLifecycleState.inactive);
      changeState(AppLifecycleState.resumed);
    }
    await tester.pump();
    await tester.pump();
    expect(batteryReads, 1);
    expect(find.text('73%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'the compact time stays beside home on a wide player with a title',
    (tester) async {
      video.horizontalScreen = false;
      await tester.pumpWidget(page(width: 780, portrait: false));
      expectInlinePosition(tester);
      expect(
        tester.getRect(clock).left - tester.getRect(home).right,
        lessThan(10),
      );
      expect(
        tester.getRect(clock).right,
        lessThan(tester.getRect(find.text('日落').first).left),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'landscape controls stay clear of the clock when the title has no room',
    (tester) async {
      video.horizontalScreen = false;
      await tester.pumpWidget(page(width: 420, portrait: false, use24h: false));
      expectInlinePosition(tester);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
