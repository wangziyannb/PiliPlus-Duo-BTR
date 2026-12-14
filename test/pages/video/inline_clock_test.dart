import 'dart:io';

import 'package:PiliPlus/common/widgets/player_bar.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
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
  late GlobalKey<HeaderControlState> header;
  late int batteryReads;
  final clock = find.byWidgetPredicate(
    (w) => w is Text && (w.semanticsLabel?.startsWith('当前时间 ') ?? false),
  );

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
    video = _Video();
    header = GlobalKey<HeaderControlState>();
    animation = AnimationController(vsync: const TestVSync(), value: 1);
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
            alwaysUse24HourFormat: use24h,
            viewPadding: EdgeInsets.only(right: sideInset),
          ),
          child: SizedBox(
            width: width,
            child: ClipRect(
              child: AppBarAni(
                controller: animation,
                isTop: true,
                removeSafeArea: false,
                child: HeaderControl(
                  key: header,
                  isPortrait: portrait,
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
      final rect = tester.getRect(clock);
      final bar = tester.getRect(find.byType(PlayerBar));
      expect(bar.contains(rect.center), isTrue);
      expect(rect.right, lessThanOrEqualTo(bar.right));
      for (final button in find.byType(IconButton).evaluate()) {
        expect(
          rect.overlaps(tester.getRect(find.byWidget(button.widget))),
          isFalse,
        );
      }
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
    expect(
      tester.getCenter(clock).dx,
      tester.getCenter(find.byType(PlayerBar)).dx,
    );
    final frame = tester.getRect(find.byType(AppBarAni));
    player.showControls.value = false;
    header.currentState!.stopClock();
    animation.value = 0;
    await tester.pump();
    expect(frame.overlaps(tester.getRect(clock)), isFalse);
    player.showControls.value = true;
    header.currentState!.startClock();
    animation.value = 1;
    await tester.pump();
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
    expect(
      tester.getRect(clock).overlaps(tester.getRect(find.text('73%'))),
      isFalse,
    );
    player.isFullScreen.value = true;
    await tester.pumpWidget(page(width: 780, portrait: false));
    expect(clock, findsOneWidget);
    expect(find.text('73%'), findsNothing);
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

  testWidgets(
    'a crowded bar keeps its button sizes and moves the clock below',
    (
      tester,
    ) async {
      const left = Key('left');
      const right = Key('right');
      const time = Key('time');
      Widget bar(double width) => Center(
        child: SizedBox(
          width: width,
          child: const PlayerBar(
            left: SizedBox(key: left, width: 84, height: 34),
            right: SizedBox(key: right, width: 252, height: 34),
            center: SizedBox(key: time, width: 50, height: 16),
          ),
        ),
      );
      for (final width in [626.0, 420.0, 386.0, 375.0, 280.0]) {
        await tester.pumpWidget(bar(width));
        final rect = tester.getRect(find.byKey(time));
        final bounds = tester.getRect(find.byType(PlayerBar));
        expect(rect.width, 50);
        expect(bounds.contains(rect.center), isTrue);
        if (width >= 386) {
          expect(rect.center.dy, bounds.center.dy);
          expect(
            rect.left,
            greaterThanOrEqualTo(tester.getRect(find.byKey(left)).right),
          );
          expect(
            rect.right,
            lessThanOrEqualTo(tester.getRect(find.byKey(right)).left),
          );
        } else {
          expect(rect.top, bounds.top + 34);
          expect(rect.center.dx, bounds.center.dx);
        }
        if (width >= 336) {
          expect(tester.getRect(find.byKey(right)).width, 252);
        }
      }
    },
  );
}
