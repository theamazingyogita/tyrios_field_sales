enum LeadFailureType { permissionDenied, notFound, loadFailed }

class LeadFailure implements Exception {
  const LeadFailure(this.type);

  final LeadFailureType type;
}
