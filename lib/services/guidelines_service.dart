// Guidelines service: Malawi Standard Treatment Guidelines (6th ed, 2023).
//
// Responsibilities:
//  - open the bundled PDF asset for the in-app viewer (pdfx);
//  - copy the asset to the device temporary directory exactly once, so it can
//    be handed to another installed PDF app;
//  - remember the last page the user was reading (SharedPreferences).
//
// The PDF asset itself is never edited, cropped or regenerated.

import 'dart:io';

import 'package:flutter/services.dart'
    show
        AssetBundle,
        ByteData,
        MethodChannel,
        MissingPluginException,
        PlatformException,
        rootBundle;
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/guidelines_constants.dart';

/// Result of asking the OS to open the PDF in another app.
enum ExternalOpenResult {
  /// Another app accepted the file.
  opened,

  /// The file was written but no installed app can display PDFs.
  noApp,

  /// Copying or launching failed for another reason.
  failed,
}

class GuidelinesService {
  GuidelinesService({
    AssetBundle? bundle,
    Future<Directory> Function()? temporaryDirectory,
    Future<ExternalOpenResult> Function(String path)? externalOpener,
  })  : _bundle = bundle ?? rootBundle,
        _temporaryDirectory = temporaryDirectory ?? _defaultTemporaryDirectory,
        _externalOpener = externalOpener ?? _openWithSystemViewer;

  /// Shared instance used by the UI.
  static final GuidelinesService instance = GuidelinesService();

  static const String _lastPageKey = 'guidelines_last_page';
  static const MethodChannel _pdfChannel = MethodChannel('voicehealth/pdf');

  final AssetBundle _bundle;
  final Future<Directory> Function() _temporaryDirectory;
  final Future<ExternalOpenResult> Function(String path) _externalOpener;

  // Cached path of the copied file, so repeated taps do not copy again.
  String? _cachedPath;

  /// Loads the PDF bytes from the asset bundle.
  Future<ByteData> loadBytes() => _bundle.load(GuidelinesConstants.pdfAssetPath);

  /// Opens the bundled asset directly for the in-app viewer.
  Future<PdfDocument> openDocument() =>
      PdfDocument.openAsset(GuidelinesConstants.pdfAssetPath);

  /// Copies the bundled PDF into the temporary directory (once) and returns
  /// the absolute path of the copy.
  Future<String> ensureTemporaryFile() async {
    final cached = _cachedPath;
    if (cached != null && await File(cached).exists()) {
      return cached;
    }

    final directory = await _temporaryDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}${GuidelinesConstants.pdfFileName}',
    );

    // Reuse a previous copy from an earlier app session.
    if (await file.exists() && await file.length() > 0) {
      _cachedPath = file.path;
      return file.path;
    }

    final data = await loadBytes();
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    _cachedPath = file.path;
    return file.path;
  }

  /// Asks the OS to open the copied PDF in another application.
  Future<ExternalOpenResult> openInExternalApp() async {
    try {
      final path = await ensureTemporaryFile();
      return await _externalOpener(path);
    } catch (_) {
      return ExternalOpenResult.failed;
    }
  }

  /// Last page the user viewed, or null when they have not opened the PDF yet.
  Future<int?> loadLastPage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final page = prefs.getInt(_lastPageKey);
      if (page == null || page < 1) return null;
      return page;
    } catch (_) {
      return null;
    }
  }

  /// Remembers the last page the user viewed.
  Future<void> saveLastPage(int page) async {
    if (page < 1) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastPageKey, page);
    } catch (_) {
      // Progress is a convenience only; never block reading because of it.
    }
  }

  /// Cache directory supplied by the native Android bridge.
  static Future<Directory> _defaultTemporaryDirectory() async {
    final path = await _pdfChannel.invokeMethod<String>('getCacheDir');
    if (path == null || path.isEmpty) {
      throw StateError('Temporary directory is unavailable on this platform.');
    }
    return Directory(path);
  }

  /// Default external opener backed by the native Android FileProvider bridge
  /// (see MainActivity.kt). Returns `noApp` when no installed app can show PDFs.
  static Future<ExternalOpenResult> _openWithSystemViewer(String path) async {    try {
      final result = await _pdfChannel.invokeMethod<String>(
        'openPdf',
        <String, String>{'path': path},
      );
      if (result == 'opened') return ExternalOpenResult.opened;
      if (result == 'noApp') return ExternalOpenResult.noApp;
      return ExternalOpenResult.failed;
    } on MissingPluginException {
      // Desktop/iOS: no native bridge registered.
      return ExternalOpenResult.failed;
    } on PlatformException {
      return ExternalOpenResult.failed;
    }
  }
}
