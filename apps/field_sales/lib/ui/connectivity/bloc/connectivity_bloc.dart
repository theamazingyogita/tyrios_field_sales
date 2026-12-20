import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'connectivity_event.dart';
part 'connectivity_state.dart';

class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  ConnectivityBloc({required ConnectivityService connectivity})
    : _connectivity = connectivity,
      super(const ConnectivityState()) {
    on<CheckConnectivityEvent>(_mapCheckConnectivityEventToState);
    on<ConnectivityChangedEvent>(_mapConnectivityChangedEventToState);
    on<HideBackOnlineEvent>(_mapHideBackOnlineEventToState);

    _subscription = _connectivity.onStatusChanged.listen(
      (isOnline) => add(ConnectivityChangedEvent(isOnline: isOnline)),
    );
  }

  static const _backOnlineDuration = Duration(seconds: 3);

  final ConnectivityService _connectivity;
  late final StreamSubscription<bool> _subscription;
  Timer? _hideTimer;

  Future<void> _mapCheckConnectivityEventToState(
    CheckConnectivityEvent event,
    Emitter<ConnectivityState> emit,
  ) async {
    final isOnline = await _connectivity.isOnline();
    emit(
      state.copyWith(
        status: isOnline
            ? ConnectivityStatus.online
            : ConnectivityStatus.offline,
      ),
    );
  }

  void _mapConnectivityChangedEventToState(
    ConnectivityChangedEvent event,
    Emitter<ConnectivityState> emit,
  ) {
    _hideTimer?.cancel();

    if (!event.isOnline) {
      emit(state.copyWith(status: ConnectivityStatus.offline));
      return;
    }

    if (state.status == ConnectivityStatus.offline) {
      emit(state.copyWith(status: ConnectivityStatus.backOnline));
      _hideTimer = Timer(
        _backOnlineDuration,
        () => add(const HideBackOnlineEvent()),
      );
    } else {
      emit(state.copyWith(status: ConnectivityStatus.online));
    }
  }

  void _mapHideBackOnlineEventToState(
    HideBackOnlineEvent event,
    Emitter<ConnectivityState> emit,
  ) {
    if (state.status == ConnectivityStatus.backOnline) {
      emit(state.copyWith(status: ConnectivityStatus.online));
    }
  }

  @override
  Future<void> close() async {
    _hideTimer?.cancel();
    await _subscription.cancel();
    return super.close();
  }
}
