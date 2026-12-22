import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/storage/local_db.dart';
import 'core/storage/server_settings.dart';
import 'data/repositories/repositories.dart';
import 'services/session_service.dart';
import 'services/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  Intl.defaultLocale = 'es';

  final session = SessionService(settings: ServerSettings());
  await session.restore();
  final db = LocalDb();
  final sync = SyncService(api: session.api, db: db);
  await sync.refreshCounts();
  final repositories = Repositories(api: session.api, db: db, sync: sync);

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider<SessionService>.value(value: session),
      ChangeNotifierProvider<SyncService>.value(value: sync),
      Provider<Repositories>.value(value: repositories),
    ],
    child: const LusaApp(),
  ));
}
