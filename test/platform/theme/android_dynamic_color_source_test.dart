import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/platform/theme/android_dynamic_color_source.dart';

import '../../support/dynamic_color_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AndroidDynamicColorSource.channelName);
  late AndroidDynamicColorSource source;
  late List<MethodCall> calls;

  void mockChannel(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(() {
    calls = <MethodCall>[];
    source = AndroidDynamicColorSource();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads and parses Android wallpaper palettes', () async {
    final payload = testDynamicColorPayload();
    mockChannel((call) async {
      if (call.method == AndroidDynamicColorSource.readPalettesMethod) {
        return payload;
      }
      return null;
    });

    final palettes = await source.readPalettes();

    expect(calls, hasLength(1));
    expect(calls.single.method, AndroidDynamicColorSource.readPalettesMethod);
    expect(palettes, isNotNull);
    expect(palettes!.primary, payload['primary']);
    expect(palettes.secondary, payload['secondary']);
    expect(palettes.tertiary, payload['tertiary']);
    expect(palettes.neutral, payload['neutral']);
    expect(palettes.neutralVariant, payload['neutralVariant']);
  });

  test('normalizes signed 32-bit Android ARGB palette values', () async {
    int signed(int color) => color >= 0x80000000 ? color - 0x100000000 : color;
    final payload = testDynamicColorPayload().map(
      (key, value) => MapEntry(
        key,
        (value! as List<int>).map(signed).toList(),
      ),
    );
    mockChannel((call) async => payload);

    final palettes = await source.readPalettes();
    final expected = testDynamicColorPalettes();

    expect(palettes, isNotNull);
    expect(palettes!.primary, expected.primary);
    expect(palettes.secondary, expected.secondary);
    expect(palettes.tertiary, expected.tertiary);
    expect(palettes.neutral, expected.neutral);
    expect(palettes.neutralVariant, expected.neutralVariant);
  });

  test('returns null when the platform reports dynamic color unavailable',
      () async {
    mockChannel((call) async => null);

    expect(await source.readPalettes(), isNull);
    expect(calls, hasLength(1));
  });

  test('returns null when the platform implementation is missing', () async {
    mockChannel((call) async {
      throw MissingPluginException('no implementation');
    });

    expect(await source.readPalettes(), isNull);
  });

  test('returns null on platform and malformed payload failures', () async {
    mockChannel((call) async {
      throw PlatformException(code: 'dynamic_color_unavailable');
    });
    expect(await source.readPalettes(), isNull);

    mockChannel((call) async => 'not a map');
    expect(await source.readPalettes(), isNull);

    final missingPalette = testDynamicColorPayload()..remove('neutral');
    mockChannel((call) async => missingPalette);
    expect(await source.readPalettes(), isNull);

    final malformed = testDynamicColorPayload();
    malformed['primary'] = <Object>['not-an-argb-color'];
    mockChannel((call) async => malformed);
    expect(await source.readPalettes(), isNull);

    final invalidLength = testDynamicColorPayload();
    invalidLength['primary'] = <int>[0xFF000000];
    mockChannel((call) async => invalidLength);
    expect(await source.readPalettes(), isNull);
  });
}
