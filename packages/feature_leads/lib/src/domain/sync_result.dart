class SyncResult {
  const SyncResult({required this.syncedCount, required this.conflictedLeads});

  final int syncedCount;
  final List<String> conflictedLeads;
}
