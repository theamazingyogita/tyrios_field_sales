import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/lead.dart';
import '../../domain/lead_repository.dart';
import '../../domain/leads_session.dart';
import '../lead_strings.dart';
import '../lead_validators.dart';
import 'bloc/lead_form_bloc.dart';

class LeadFormScreen extends StatelessWidget {
  const LeadFormScreen({super.key, this.leadId});

  final String? leadId;

  @override
  Widget build(BuildContext context) {
    final leadRepository = context.read<LeadRepository>();
    final id = leadId;
    final lead = id == null ? null : leadRepository.getLead(id);

    if (id != null && lead == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text(LeadStrings.leadNotFound)),
      );
    }

    return BlocProvider(
      create: (_) => LeadFormBloc(leadRepository: leadRepository, lead: lead),
      child: LeadFormView(
        lead: lead,
        isManager: context.read<LeadsSession>().isManager,
      ),
    );
  }
}

class LeadFormView extends StatefulWidget {
  const LeadFormView({super.key, this.lead, required this.isManager});

  final Lead? lead;
  final bool isManager;

  @override
  State<LeadFormView> createState() => _LeadFormViewState();
}

class _LeadFormViewState extends State<LeadFormView> {
  final _formKey = GlobalKey<FormState>();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  late final _nameController = TextEditingController(text: widget.lead?.name);
  late final _companyController = TextEditingController(
    text: widget.lead?.company,
  );
  late final _phoneController = TextEditingController(text: widget.lead?.phone);
  late LeadStatus _status = widget.lead?.status ?? LeadStatus.newLead;

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<LeadStatus> get _statusOptions {
    return LeadStatus.values
        .where(
          (status) =>
              widget.isManager ||
              !status.isClosed ||
              status == widget.lead?.status,
        )
        .toList();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<LeadFormBloc>().add(
      OnClickSaveLeadEvent(
        name: _nameController.text,
        company: _companyController.text,
        phone: _phoneController.text,
        status: _status,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.lead != null;

    return BlocConsumer<LeadFormBloc, LeadFormState>(
      listener: (context, state) {
        switch (state.status) {
          case LeadFormStatus.success:
            Navigator.of(context).pop();
          case LeadFormStatus.permissionDenied:
            _showMessage(LeadStrings.managerOnlyStatusError);
          case LeadFormStatus.failure:
            _showMessage(LeadStrings.saveLeadError);
          case LeadFormStatus.initial:
          case LeadFormStatus.saving:
            break;
        }
      },
      builder: (context, state) {
        final isSaving = state.status == LeadFormStatus.saving;

        return Scaffold(
          appBar: AppBar(
            title: Text(isEditing ? LeadStrings.editLead : LeadStrings.newLead),
          ),
          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: ListView(
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(60)],
                    decoration: const InputDecoration(
                      labelText: LeadStrings.name,
                      border: OutlineInputBorder(),
                    ),
                    validator: LeadValidators.name,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _companyController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    decoration: const InputDecoration(
                      labelText: LeadStrings.company,
                      border: OutlineInputBorder(),
                    ),
                    validator: LeadValidators.company,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      LengthLimitingTextInputFormatter(15),
                    ],
                    decoration: const InputDecoration(
                      labelText: LeadStrings.phone,
                      hintText: LeadStrings.phoneHint,
                      border: OutlineInputBorder(),
                    ),
                    validator: LeadValidators.phone,
                  ),
                  const SizedBox(height: 16),
                  Listener(
                    onPointerDown: (_) => FocusScope.of(context).unfocus(),
                    child: DropdownMenuFormField<LeadStatus>(
                      initialSelection: _status,
                      expandedInsets: EdgeInsets.zero,
                      label: const Text(LeadStrings.status),
                      dropdownMenuEntries: _statusOptions
                          .map(
                            (status) => DropdownMenuEntry(
                              value: status,
                              label: LeadStrings.statusLabel(status),
                            ),
                          )
                          .toList(),
                      onSelected: (value) {
                        if (value != null) setState(() => _status = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: isSaving ? null : _save,
                    child: isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(LeadStrings.save),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
