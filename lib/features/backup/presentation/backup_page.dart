import "package:aks_workertrack/shared/widgets/app_shell.dart";
import "package:flutter/material.dart";

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Backup & Restore",
      body: const ComingSoonBody(
        icon: Icons.backup_outlined,
        label: "Backup & Restore",
      ),
    );
  }
}
