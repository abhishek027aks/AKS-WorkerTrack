import 'package:aks_workertrack/config/app.dart';
import 'package:aks_workertrack/database/app_database.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Database instance ke getter ko access karke initialize kar rahe hain
  await AppDatabase.instance.database;

  runApp(const ProviderScope(child: WorkerTrackApp()));
}