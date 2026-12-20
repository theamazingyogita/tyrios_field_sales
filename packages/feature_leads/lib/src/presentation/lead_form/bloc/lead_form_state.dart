part of 'lead_form_bloc.dart';

enum LeadFormStatus { initial, saving, success, failure, permissionDenied }

class LeadFormState extends Equatable {
  const LeadFormState({this.status = LeadFormStatus.initial});

  final LeadFormStatus status;

  LeadFormState copyWith({LeadFormStatus? status}) {
    return LeadFormState(status: status ?? this.status);
  }

  @override
  List<Object?> get props => [status];
}
