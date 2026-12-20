part of 'lead_list_bloc.dart';

abstract class LeadListEvent extends Equatable {
  const LeadListEvent();

  @override
  List<Object?> get props => [];
}

class LoadLeadsEvent extends LeadListEvent {
  const LoadLeadsEvent();
}

class RefreshLeadsEvent extends LeadListEvent {
  const RefreshLeadsEvent({this.completer});

  final Completer<void>? completer;
}

class LoadMoreLeadsEvent extends LeadListEvent {
  const LoadMoreLeadsEvent();
}

class SearchLeadsEvent extends LeadListEvent {
  const SearchLeadsEvent(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class ConnectivityChangedEvent extends LeadListEvent {
  const ConnectivityChangedEvent(this.isOnline);

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

class LeadsSyncedEvent extends LeadListEvent {
  const LeadsSyncedEvent(this.result);

  final SyncResult result;
}
