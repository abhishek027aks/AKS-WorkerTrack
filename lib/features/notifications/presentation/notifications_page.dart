import "package:aks_workertrack/shared/widgets/app_shell.dart";
import "package:flutter/material.dart";

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Notifications",
      body: const ComingSoonBody(
        icon: Icons.notifications_none,
        label: "Notifications",
      ),
    );
  }
}
