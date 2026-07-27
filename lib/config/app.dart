import 'package:aks_workertrack/config/router.dart';
import 'package:aks_workertrack/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class WorkerTrackApp extends StatelessWidget {
  const WorkerTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AKS WorkerTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
    );
  }
}
