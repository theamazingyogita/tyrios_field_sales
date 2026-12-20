import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/lead.dart';
import '../../../domain/lead_repository.dart';
import '../../../domain/sync_result.dart';

part 'lead_list_event.dart';
part 'lead_list_state.dart';

class LeadListBloc extends Bloc<LeadListEvent, LeadListState> {
  LeadListBloc({required LeadRepository leadRepository})
    : _leadRepository = leadRepository,
      super(const LeadListState()) {
    on<LoadLeadsEvent>(_mapLoadLeadsEventToState);
    on<RefreshLeadsEvent>(_mapRefreshLeadsEventToState);
    on<LoadMoreLeadsEvent>(_mapLoadMoreLeadsEventToState);
    on<SearchLeadsEvent>(_mapSearchLeadsEventToState);
    on<ConnectivityChangedEvent>(_mapConnectivityChangedEventToState);
    on<LeadsSyncedEvent>(_mapLeadsSyncedEventToState);

    _onlineSubscription = _leadRepository.onlineChanges.listen(
      (isOnline) => add(ConnectivityChangedEvent(isOnline)),
    );
    _syncSubscription = _leadRepository.syncResults.listen(
      (result) => add(LeadsSyncedEvent(result)),
    );
  }

  final LeadRepository _leadRepository;
  late final StreamSubscription<bool> _onlineSubscription;
  late final StreamSubscription<SyncResult> _syncSubscription;

  Future<void> _mapLoadLeadsEventToState(
    LoadLeadsEvent event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(status: LeadListStatus.loading));
    await _loadFirstPage(emit, state.query);
  }

  Future<void> _mapRefreshLeadsEventToState(
    RefreshLeadsEvent event,
    Emitter<LeadListState> emit,
  ) async {
    await _loadFirstPage(emit, state.query);
    event.completer?.complete();
  }

  Future<void> _mapSearchLeadsEventToState(
    SearchLeadsEvent event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(status: LeadListStatus.loading, query: event.query));
    await _loadFirstPage(emit, event.query);
  }

  Future<void> _mapConnectivityChangedEventToState(
    ConnectivityChangedEvent event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(isOffline: !event.isOnline));
    if (event.isOnline) await _loadFirstPage(emit, state.query);
  }

  Future<void> _mapLeadsSyncedEventToState(
    LeadsSyncedEvent event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(conflictedLeads: event.result.conflictedLeads));
    await _loadFirstPage(emit, state.query);
  }

  Future<void> _mapLoadMoreLeadsEventToState(
    LoadMoreLeadsEvent event,
    Emitter<LeadListState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;

    emit(state.copyWith(isLoadingMore: true));
    try {
      final nextPage = state.page + 1;
      final result = await _leadRepository.getLeads(
        page: nextPage,
        query: state.query,
      );
      emit(
        state.copyWith(
          leads: [...state.leads, ...result.leads],
          page: nextPage,
          hasMore: result.hasMore,
          isLoadingMore: false,
          isOffline: result.isOffline,
          pendingIds: result.pendingIds,
        ),
      );
    } catch (_) {
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _loadFirstPage(Emitter<LeadListState> emit, String query) async {
    try {
      final result = await _leadRepository.getLeads(page: 1, query: query);
      if (query != state.query) return;
      emit(
        state.copyWith(
          status: LeadListStatus.success,
          leads: result.leads,
          page: 1,
          hasMore: result.hasMore,
          isOffline: result.isOffline,
          pendingIds: result.pendingIds,
        ),
      );
    } catch (_) {
      emit(state.copyWith(status: LeadListStatus.failure));
    }
  }

  @override
  Future<void> close() async {
    await _onlineSubscription.cancel();
    await _syncSubscription.cancel();
    return super.close();
  }
}
