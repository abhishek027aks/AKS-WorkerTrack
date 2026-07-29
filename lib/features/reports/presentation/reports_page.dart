import "package:aks_workertrack/shared/widgets/app_shell.dart";
import "package:flutter/material.dart";

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Reports",
      body: const ComingSoonBody(
        icon: Icons.description_outlined,
        label: "Reports",
      ),
    );
  }
}
