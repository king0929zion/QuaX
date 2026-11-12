// Screenshot harness for the Halftone redesign. Renders real app widgets with
// the recorded X fixtures, the bundled Halftone fonts and the Halftone theme,
// and writes PNGs when HALFTONE_SHOTS points at a directory.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/theme.dart';
import 'package:quax/halftone/tokens.dart';
import 'package:quax/ui/back_interceptors.dart';
import 'package:quax/ui/locale_fallback.dart';
import 'package:provider/provider.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../tweet/pump_tweets.dart';

final String? shotsDir = Platform.environment['HALFTONE_SHOTS'];

Future<void> _loadFamily(String family, List<String> files) async {
  final loader = FontLoader(family);
  var any = false;
  for (final f in files) {
    final file = File(f);
    if (!file.existsSync()) continue;
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    any = true;
  }
  if (any) await loader.load();
}

/// Loads Archivo, IBM Plex Mono, a CJK fallback and the Material icons.
Future<void> loadShotFonts() async {
  const h = 'assets/fonts/halftone';
  await _loadFamily('Archivo', [for (final w in [400, 500, 600, 700, 800]) '$h/Archivo-$w.ttf']);
  await _loadFamily('IBMPlexMono',
      ['$h/IBMPlexMono-Regular.ttf', '$h/IBMPlexMono-Medium.ttf', '$h/IBMPlexMono-SemiBold.ttf']);
  final cjk = Platform.environment['HALFTONE_CJK_DIR'] ?? '/workspace/work/shotfonts';
  await _loadFamily('Noto Sans SC', ['$cjk/NotoSansSC-Regular.otf', '$cjk/NotoSansSC-Bold.otf']);
  await _loadFamily('Noto Emoji', ['$cjk/NotoEmoji.ttf']);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/big/flutter';
  await _loadFamily('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  await _loadFamily('NotoSansMathAccents', ['assets/fonts/NotoSansMath-Accents.ttf']);
}

final GlobalKey shotKey = GlobalKey();

const shotLocale = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');

/// Pumps [screen] in a phone-sized view under the Halftone theme.
Future<void> pumpShotApp(WidgetTester tester, Widget screen,
    {Brightness brightness = Brightness.light,
    Map<String, dynamic> prefs = const {},
    Locale locale = shotLocale,
    Widget Function(Widget app)? aboveApp}) async {
  VisibilityDetectorController.instance.updateInterval = Duration.zero;
  tester.view
    ..physicalSize = const Size(1080, 2340)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PrefService(
    service: PrefServiceCache(defaults: {
      optionThemeTrueBlack: false,
      optionThemeTrueBlackTweetCards: false,
      optionLocale: 'zh_Hans',
      optionNonConfirmationBiasMode: false,
      alwaysShowFullTweetContents: false,
      optionUseAbsoluteTimestamp: false,
      optionImageQuality: 'medium',
      optionMediaVideoQuality: 'medium',
      optionMediaDisableAutoload: false,
      optionMediaDefaultMute: true,
      optionMediaDefaultLoop: false,
      optionMediaDefaultAutoPlay: false,
      optionMediaBackgroundPlayback: true,
      optionTweetsHideSensitive: true,
      optionDefaultProfileTab: 'posts',
      optionShowNavigationLabels: true,
      optionDisableAnimations: false,
      ...prefs,
    }),
    child: Provider(create: (_) => BackInterceptors(), child: withAppModels((aboveApp ?? (app) => app)(RepaintBoundary(
      key: shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: L10n.delegate.supportedLocales,
        locale: locale,
        theme: buildHalftoneTheme(Brightness.light),
        darkTheme: buildHalftoneTheme(Brightness.dark),
        themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) {
          return child!;
        },
        home: screen,
      ),
    )))),
  ));
}

/// Lets requests and entrance animations finish without waiting for spinners.
Future<void> settleShot(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Images load and decode outside the fake clock
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Writes the current frame to `$HALFTONE_SHOTS/<name>.png`.
Future<void> saveShot(WidgetTester tester, String name) async {
  final dir = shotsDir;
  if (dir == null) return;
  final boundary = shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  Directory(dir).createSync(recursive: true);
  File('$dir/$name.png').writeAsBytesSync(bytes!);
}

/// Answers image requests with a flat 48×48 PNG whose colour depends on the
/// address, so avatars and media read as Halftone planes in the shots.
class ShotImageHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _ShotClient();
}

const _palette = [
  [0x11, 0x11, 0x10],
  [0xD8, 0x26, 0x1E],
  [0x6B, 0x68, 0x66],
  [0xE4, 0xE2, 0xDF],
  [0x2A, 0x29, 0x27],
  [0xC9, 0xC4, 0xBC],
];

Uint8List _pngFor(Uri url) {
  final c = _palette[url.toString().hashCode.abs() % _palette.length];
  const w = 48, hgt = 48;
  final raw = BytesBuilder();
  for (var y = 0; y < hgt; y++) {
    raw.addByte(0);
    for (var x = 0; x < w; x++) {
      // a subtle halftone dot in the corner, like the prototype's media planes
      final dx = x - 34, dy = y - 14;
      final dot = dx * dx + dy * dy < 100;
      raw.add(dot ? [0xD8, 0x26, 0x1E, 255] : [c[0], c[1], c[2], 255]);
    }
  }
  final idat = ZLibEncoder().convert(raw.toBytes());
  final out = BytesBuilder()..add([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final len = ByteData(4)..setUint32(0, data.length);
    out.add(len.buffer.asUint8List());
    final td = [...type.codeUnits, ...data];
    out.add(td);
    final crc = ByteData(4)..setUint32(0, _crc32(td));
    out.add(crc.buffer.asUint8List());
  }

  final ihdr = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, hgt)
    ..setUint8(8, 8)
    ..setUint8(9, 6)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  chunk('IHDR', ihdr.buffer.asUint8List());
  chunk('IDAT', idat);
  chunk('IEND', const []);
  return out.toBytes();
}

int _crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

class _ShotClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _ShotRequest(url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async => _ShotRequest(url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ShotRequest implements HttpClientRequest {
  _ShotRequest(this.url);

  final Uri url;

  @override
  final HttpHeaders headers = _ShotHeaders();

  @override
  Future<HttpClientResponse> close() async => _ShotResponse(_pngFor(url));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ShotHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ShotResponse extends Stream<List<int>> implements HttpClientResponse {
  _ShotResponse(this.bytes);

  final Uint8List bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(bytes.toList()).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Colours used by assertions in the screenshot tests.
HalftoneColors halftoneOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).extension<HalftoneColors>()!;
