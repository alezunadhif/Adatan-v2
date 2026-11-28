import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Result of an export attempt, so the UI can report the exact outcome.
class ExportResult {
  const ExportResult.success(this.path) : error = null;
  const ExportResult.failure(this.error) : path = null;

  final String? path;
  final String? error;

  bool get ok => path != null;
}

/// Writes a backup or export payload to the documents directory and offers it
/// through the platform share sheet.
///
/// Nothing leaves the device unless the user picks a destination in the share
/// sheet; the app itself never uploads.
class ExportService {
  const ExportService();

  /// Shares [content] as `<fileStem>.<extension>`.
  Future<ExportResult> shareText({
    required String content,
    required String fileStem,
    required String extension,
    required String mimeType,
    String? subject,
  }) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, '$fileStem.$extension'));
      await file.writeAsString(content, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: mimeType)],
          subject: subject ?? "'Adatan — $fileStem",
        ),
      );
      return ExportResult.success(file.path);
    } on Object catch (error) {
      return ExportResult.failure(error.toString());
    }
  }

  /// Raw JSON backup.
  Future<ExportResult> shareJson({
    required String content,
    required String fileStem,
  }) => shareText(
    content: content,
    fileStem: fileStem,
    extension: 'json',
    mimeType: 'application/json',
  );

  /// Passphrase-protected AES-256 backup (`.adatan.enc`).
  Future<ExportResult> shareEncrypted({
    required String content,
    required String fileStem,
  }) => shareText(
    content: content,
    fileStem: fileStem,
    extension: 'adatan.enc',
    mimeType: 'text/plain',
  );

  /// CSV export of a month of history.
  Future<ExportResult> shareMonthCsv({
    required String content,
    required String fileStem,
  }) => shareText(
    content: content,
    fileStem: fileStem,
    extension: 'csv',
    mimeType: 'text/csv',
  );
}
