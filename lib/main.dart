import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/database/database_helper.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = await _openRepository();
  runApp(
    AdatanApp(
      repository: repository,
      notificationService: createNotificationService(),
    ),
  );
}

/// Opens the SQLite database, falling back to an in-memory store on platforms
/// without a writable app-support directory (web builds).
Future<DatabaseHelper> _openRepository() async {
  try {
    return await DatabaseHelper.open();
  } on Object {
    return DatabaseHelper.memory();
  }
}
