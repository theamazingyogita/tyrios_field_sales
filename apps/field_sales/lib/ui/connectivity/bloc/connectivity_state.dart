part of 'connectivity_bloc.dart';

enum ConnectivityStatus { unknown, online, offline, backOnline }

class ConnectivityState extends Equatable {
  const ConnectivityState({this.status = ConnectivityStatus.unknown});

  final ConnectivityStatus status;

  ConnectivityState copyWith({ConnectivityStatus? status}) {
    return ConnectivityState(status: status ?? this.status);
  }

  @override
  List<Object?> get props => [status];
}
