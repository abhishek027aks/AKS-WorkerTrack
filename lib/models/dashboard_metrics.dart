class DashboardMetrics {
  const DashboardMetrics({
    required this.totalWorkers,
    required this.presentToday,
    required this.absentToday,
    required this.halfDayToday,
    required this.leaveToday,
    required this.activeSites,
    required this.totalAdvance,
    required this.totalWorkValue,
    required this.outstandingBalance,
    required this.pendingSettlements,
    required this.materialsIssued,
    required this.todayWorkValue,
  });

  final int totalWorkers, presentToday, absentToday, halfDayToday, leaveToday;
  final int activeSites, pendingSettlements, materialsIssued;
  final double totalAdvance, totalWorkValue, outstandingBalance, todayWorkValue;
}
