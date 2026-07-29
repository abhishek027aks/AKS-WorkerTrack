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

  const DashboardMetrics.empty()
      : totalWorkers = 0,
        presentToday = 0,
        absentToday = 0,
        halfDayToday = 0,
        leaveToday = 0,
        activeSites = 0,
        totalAdvance = 0,
        totalWorkValue = 0,
        outstandingBalance = 0,
        pendingSettlements = 0,
        materialsIssued = 0,
        todayWorkValue = 0;

  final int totalWorkers;
  final int presentToday;
  final int absentToday;
  final int halfDayToday;
  final int leaveToday;

  final int activeSites;
  final int pendingSettlements;
  final int materialsIssued;

  final double totalAdvance;
  final double totalWorkValue;
  final double outstandingBalance;
  final double todayWorkValue;
}