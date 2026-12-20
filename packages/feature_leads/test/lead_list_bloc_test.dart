import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/src/presentation/lead_list/bloc/lead_list_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final leads = List.generate(
    25,
    (index) =>
        testLead('$index', name: index.isEven ? 'Asha $index' : 'Ravi $index'),
  );
  late FakeLeadRepository repository;

  setUp(() {
    repository = FakeLeadRepository(leads);
  });

  blocTest<LeadListBloc, LeadListState>(
    'loads the first page of 20 leads',
    build: () => LeadListBloc(leadRepository: repository),
    act: (bloc) => bloc.add(const LoadLeadsEvent()),
    expect: () => [
      const LeadListState(status: LeadListStatus.loading),
      isA<LeadListState>()
          .having((state) => state.status, 'status', LeadListStatus.success)
          .having((state) => state.leads.length, 'leads', 20)
          .having((state) => state.hasMore, 'hasMore', true),
    ],
  );

  blocTest<LeadListBloc, LeadListState>(
    'loads the next page when scrolled to the end',
    build: () => LeadListBloc(leadRepository: repository),
    seed: () => LeadListState(
      status: LeadListStatus.success,
      leads: leads.take(20).toList(),
      hasMore: true,
    ),
    act: (bloc) => bloc.add(const LoadMoreLeadsEvent()),
    expect: () => [
      isA<LeadListState>().having(
        (state) => state.isLoadingMore,
        'isLoadingMore',
        true,
      ),
      isA<LeadListState>()
          .having((state) => state.leads.length, 'leads', 25)
          .having((state) => state.page, 'page', 2)
          .having((state) => state.hasMore, 'hasMore', false),
    ],
  );

  blocTest<LeadListBloc, LeadListState>(
    'searches by name',
    build: () => LeadListBloc(leadRepository: repository),
    act: (bloc) => bloc.add(const SearchLeadsEvent('Asha')),
    expect: () => [
      const LeadListState(status: LeadListStatus.loading, query: 'Asha'),
      isA<LeadListState>().having(
        (state) => state.leads.every((lead) => lead.name.contains('Asha')),
        'only matching leads',
        true,
      ),
    ],
  );

  blocTest<LeadListBloc, LeadListState>(
    'shows the error state when loading fails',
    build: () => LeadListBloc(leadRepository: repository..shouldFail = true),
    act: (bloc) => bloc.add(const LoadLeadsEvent()),
    expect: () => const [
      LeadListState(status: LeadListStatus.loading),
      LeadListState(status: LeadListStatus.failure),
    ],
  );

  blocTest<LeadListBloc, LeadListState>(
    'shows the offline banner when the connection drops',
    build: () => LeadListBloc(leadRepository: repository),
    act: (bloc) => repository.onlineController.add(false),
    expect: () => const [LeadListState(isOffline: true)],
  );
}
