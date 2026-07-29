import "package:aks_workertrack/shared/widgets/app_shell.dart";
import "package:flutter/material.dart";

class SettlementPage extends StatelessWidget {
  const SettlementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Salary Settlement",
      body: const ComingSoonBody(
        icon: Icons.receipt_long_outlined,
        label: "Salary Settlement",
      ),
    );
  }
}
