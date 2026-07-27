import 'package:aks_workertrack/config/app.dart';
import 'package:aks_workertrack/database/app_database.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.initialize();
  runApp(const ProviderScope(child: WorkerTrackApp()));
}
