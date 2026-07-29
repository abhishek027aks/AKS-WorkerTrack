import "package:aks_workertrack/shared/widgets/app_shell.dart";
import "package:flutter/material.dart";

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Settings",
      body: const ComingSoonBody(
        icon: Icons.settings_outlined,
        label: "Settings",
      ),
    );
  }
}
