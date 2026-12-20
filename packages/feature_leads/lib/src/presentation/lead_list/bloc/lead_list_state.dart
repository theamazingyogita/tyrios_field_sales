part of 'lead_list_bloc.dart';

enum LeadListStatus { initial, loading, success, failure }

class LeadListState extends Equatable {
  const LeadListState({
    this.status = LeadListStatus.initial,
    this.leads = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.query = '',
    this.isOffline = false,
    this.pendingIds = const {},
    this.conflictedLeads = const [],
  });

  final LeadListStatus status;
  final List<Lead> leads;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String query;
  final bool isOffline;
  final Set<String> pendingIds;
  final List<String> conflictedLeads;

  LeadListState copyWith({
    LeadListStatus? status,
    List<Lead>? leads,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? query,
    bool? isOffline,
    Set<String>? pendingIds,
    List<String>? conflictedLeads,
  }) {
    return LeadListState(
      status: status ?? this.status,
      leads: leads ?? this.leads,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      query: query ?? this.query,
      isOffline: isOffline ?? this.isOffline,
      pendingIds: pendingIds ?? this.pendingIds,
      conflictedLeads: conflictedLeads ?? this.conflictedLeads,
    );
  }

  @override
  List<Object?> get props => [
    status,
    leads,
    page,
    hasMore,
    isLoadingMore,
    query,
    isOffline,
    pendingIds,
    conflictedLeads,
  ];
}
