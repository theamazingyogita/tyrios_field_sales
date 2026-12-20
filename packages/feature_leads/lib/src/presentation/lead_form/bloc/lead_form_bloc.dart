import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/lead.dart';
import '../../../domain/lead_failure.dart';
import '../../../domain/lead_repository.dart';

part 'lead_form_event.dart';
part 'lead_form_state.dart';

class LeadFormBloc extends Bloc<LeadFormEvent, LeadFormState> {
  LeadFormBloc({required LeadRepository leadRepository, this.lead})
    : _leadRepository = leadRepository,
      super(const LeadFormState()) {
    on<OnClickSaveLeadEvent>(_mapOnClickSaveLeadEventToState);
  }

  final LeadRepository _leadRepository;
  final Lead? lead;

  Future<void> _mapOnClickSaveLeadEventToState(
    OnClickSaveLeadEvent event,
    Emitter<LeadFormState> emit,
  ) async {
    emit(state.copyWith(status: LeadFormStatus.saving));
    try {
      final name = event.name.trim();
      final company = event.company.trim();
      final phone = event.phone.replaceAll(' ', '');
      final existing = lead;

      if (existing == null) {
        await _leadRepository.createLead(
          name: name,
          company: company,
          phone: phone,
          status: event.status,
        );
      } else {
        await _leadRepository.updateLead(
          existing.copyWith(
            name: name,
            company: company,
            phone: phone,
            status: event.status,
          ),
        );
      }
      emit(state.copyWith(status: LeadFormStatus.success));
    } on LeadFailure catch (failure) {
      final status = failure.type == LeadFailureType.permissionDenied
          ? LeadFormStatus.permissionDenied
          : LeadFormStatus.failure;
      emit(state.copyWith(status: status));
    } catch (_) {
      emit(state.copyWith(status: LeadFormStatus.failure));
    }
  }
}
