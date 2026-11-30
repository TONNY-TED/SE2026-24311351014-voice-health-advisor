// Unit tests for GuidelinesService: asset load, one-time copy to the temporary
// directory, external-open outcomes, and last-page persistence.

import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthcare_assistant/constants/guidelines_constants.dart';
import 'package:healthcare_assistant/services/guidelines_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory asset bundle so tests never touch the real 4 MB PDF.
class _FakeAssetBundle extends AssetBundle {
  _FakeAssetBundle(this.bytes, {this.fail = false});

  final List<int> bytes;
  final bool fail;
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    loads++;
    if (fail) {
      throw FlutterError('Asset not found: $key');
    }
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async => '';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('guidelines_service_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('loadBytes reads the bundled PDF asset', () async {
    final bundle = _FakeAssetBundle(<int>[1, 2, 3, 4]);
    final service = GuidelinesService(bundle: bundle);

    final data = await service.loadBytes();

    expect(data.lengthInBytes, 4);
    expect(data.buffer.asUint8List(), <int>[1, 2, 3, 4]);
    expect(bundle.loads, 1);
  });

  test('loadBytes propagates a missing-asset error', () async {
    final service = GuidelinesService(bundle: _FakeAssetBundle(<int>[], fail: true));

    await expectLater(service.loadBytes(), throwsA(isA<FlutterError>()));
  });

  test('ensureTemporaryFile copies the asset once and reuses the copy', () async {
    final bundle = _FakeAssetBundle(<int>[10, 20, 30]);
    final service = GuidelinesService(
      bundle: bundle,
      temporaryDirectory: () async => tempDir,
    );

    final first = await service.ensureTemporaryFile();
    expect(File(first).existsSync(), isTrue);
    expect(File(first).readAsBytesSync(), <int>[10, 20, 30]);
    expect(first, endsWith(GuidelinesConstants.pdfFileName));

    final second = await service.ensureTemporaryFile();
    expect(second, first);
    // Cached copy: the asset must not be read a second time.
    expect(bundle.loads, 1);
  });

  test('a new service instance reuses a file copied earlier', () async {
    final path = '${tempDir.path}${Platform.pathSeparator}'
        '${GuidelinesConstants.pdfFileName}';
    File(path).writeAsBytesSync(<int>[7, 8, 9]);

    final bundle = _FakeAssetBundle(<int>[1]);
    final service = GuidelinesService(
      bundle: bundle,
      temporaryDirectory: () async => tempDir,
    );

    expect(await service.ensureTemporaryFile(), path);
    expect(bundle.loads, 0);
  });

  test('ensureTemporaryFile surfaces copy errors', () async {
    final service = GuidelinesService(
      bundle: _FakeAssetBundle(<int>[], fail: true),
      temporaryDirectory: () async => tempDir,
    );

    await expectLater(
      service.ensureTemporaryFile(),
      throwsA(isA<FlutterError>()),
    );
  });

  test('openInExternalApp reports opened and passes the copied path', () async {
    String? openedPath;
    final service = GuidelinesService(
      bundle: _FakeAssetBundle(<int>[1, 2]),
      temporaryDirectory: () async => tempDir,
      externalOpener: (path) async {
        openedPath = path;
        return ExternalOpenResult.opened;
      },
    );

    expect(await service.openInExternalApp(), ExternalOpenResult.opened);
    expect(openedPath, isNotNull);
    expect(File(openedPath!).existsSync(), isTrue);
  });

  test('openInExternalApp reports noApp when no PDF app is installed', () async {
    final service = GuidelinesService(
      bundle: _FakeAssetBundle(<int>[1]),
      temporaryDirectory: () async => tempDir,
      externalOpener: (_) async => ExternalOpenResult.noApp,
    );

    expect(await service.openInExternalApp(), ExternalOpenResult.noApp);
  });

  test('openInExternalApp reports failed when launching throws', () async {
    final service = GuidelinesService(
      bundle: _FakeAssetBundle(<int>[1]),
      temporaryDirectory: () async => tempDir,
      externalOpener: (_) async => throw StateError('boom'),
    );

    expect(await service.openInExternalApp(), ExternalOpenResult.failed);
  });

  test('last page round-trips through local storage', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final service = GuidelinesService();

    expect(await service.loadLastPage(), isNull);
    await service.saveLastPage(42);
    expect(await service.loadLastPage(), 42);
    // Invalid pages are ignored.
    await service.saveLastPage(0);
    expect(await service.loadLastPage(), 42);
  });
}
