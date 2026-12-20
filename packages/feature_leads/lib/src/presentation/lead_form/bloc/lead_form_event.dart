part of 'lead_form_bloc.dart';

abstract class LeadFormEvent extends Equatable {
  const LeadFormEvent();

  @override
  List<Object?> get props => [];
}

class OnClickSaveLeadEvent extends LeadFormEvent {
  const OnClickSaveLeadEvent({
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
  });

  final String name;
  final String company;
  final String phone;
  final LeadStatus status;

  @override
  List<Object?> get props => [name, company, phone, status];
}
