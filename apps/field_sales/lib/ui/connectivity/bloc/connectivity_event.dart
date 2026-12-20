part of 'connectivity_bloc.dart';

abstract class ConnectivityEvent extends Equatable {
  const ConnectivityEvent();

  @override
  List<Object?> get props => [];
}

class CheckConnectivityEvent extends ConnectivityEvent {
  const CheckConnectivityEvent();
}

class ConnectivityChangedEvent extends ConnectivityEvent {
  const ConnectivityChangedEvent({required this.isOnline});

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

class HideBackOnlineEvent extends ConnectivityEvent {
  const HideBackOnlineEvent();
}
