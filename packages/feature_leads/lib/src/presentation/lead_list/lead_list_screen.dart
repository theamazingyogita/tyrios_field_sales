import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/lead_repository.dart';
import '../../domain/leads_session.dart';
import '../lead_strings.dart';
import 'bloc/lead_list_bloc.dart';
import 'widgets/lead_tile.dart';
import 'widgets/message_view.dart';

class LeadListScreen extends StatelessWidget {
  const LeadListScreen({
    super.key,
    required this.onCreateLead,
    required this.onOpenLead,
    required this.onLogout,
  });

  final Future<void> Function() onCreateLead;
  final Future<void> Function(String leadId) onOpenLead;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          LeadListBloc(leadRepository: context.read<LeadRepository>())
            ..add(const LoadLeadsEvent()),
      child: LeadListView(
        onCreateLead: onCreateLead,
        onOpenLead: onOpenLead,
        onLogout: onLogout,
      ),
    );
  }
}

class LeadListView extends StatefulWidget {
  const LeadListView({
    super.key,
    required this.onCreateLead,
    required this.onOpenLead,
    required this.onLogout,
  });

  final Future<void> Function() onCreateLead;
  final Future<void> Function(String leadId) onOpenLead;
  final Future<void> Function() onLogout;

  @override
  State<LeadListView> createState() => _LeadListViewState();
}

class _LeadListViewState extends State<LeadListView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<LeadListBloc>().add(const LoadMoreLeadsEvent());
    }
  }

  Future<void> _openForm(Future<void> Function() open) async {
    FocusScope.of(context).unfocus();
    final bloc = context.read<LeadListBloc>();
    await open();
    bloc.add(const RefreshLeadsEvent());
  }

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<LeadListBloc>().add(RefreshLeadsEvent(completer: completer));
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.read<LeadsSession>().isManager;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text(LeadStrings.leads),
        actions: [
          Center(
            child: Text(
              isManager ? LeadStrings.roleManager : LeadStrings.roleRep,
            ),
          ),
          IconButton(
            tooltip: LeadStrings.logOut,
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      floatingActionButton: isKeyboardOpen
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(widget.onCreateLead),
              icon: const Icon(Icons.add),
              label: const Text(LeadStrings.newLead),
            ),
      body: BlocConsumer<LeadListBloc, LeadListState>(
        listenWhen: (previous, current) =>
            previous.conflictedLeads != current.conflictedLeads &&
            current.conflictedLeads.isNotEmpty,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LeadStrings.conflictMessage(state.conflictedLeads)),
            ),
          );
        },
        builder: (context, state) {
          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: LeadStrings.searchByName,
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => context.read<LeadListBloc>().add(
                      SearchLeadsEvent(value),
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: _buildBody(state),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(LeadListState state) {
    switch (state.status) {
      case LeadListStatus.initial:
      case LeadListStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LeadListStatus.failure:
        return MessageView(
          message: LeadStrings.loadLeadsError,
          buttonText: LeadStrings.retry,
          onPressed: () =>
              context.read<LeadListBloc>().add(const LoadLeadsEvent()),
        );
      case LeadListStatus.success:
        if (state.leads.isEmpty) {
          return const MessageView(message: LeadStrings.noLeads);
        }
        return ListView.separated(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: state.leads.length + (state.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            if (index >= state.leads.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final lead = state.leads[index];
            return LeadTile(
              lead: lead,
              isPending: state.pendingIds.contains(lead.id),
              onTap: () => _openForm(() => widget.onOpenLead(lead.id)),
            );
          },
        );
    }
  }
}
