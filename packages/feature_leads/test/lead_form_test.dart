import 'package:feature_leads/src/domain/lead.dart';
import 'package:feature_leads/src/domain/lead_repository.dart';
import 'package:feature_leads/src/domain/leads_session.dart';
import 'package:feature_leads/src/presentation/lead_form/lead_form_screen.dart';
import 'package:feature_leads/src/presentation/lead_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  Future<void> pumpForm(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<LeadsSession>.value(value: FakeLeadsSession()),
          RepositoryProvider<LeadRepository>.value(
            value: FakeLeadRepository([]),
          ),
        ],
        child: const MaterialApp(home: LeadFormScreen()),
      ),
    );
  }

  testWidgets('shows errors when the form is empty', (tester) async {
    await pumpForm(tester);

    await tester.tap(find.text(LeadStrings.save));
    await tester.pump();

    expect(find.text(LeadStrings.nameEmptyError), findsOneWidget);
    expect(find.text(LeadStrings.companyEmptyError), findsOneWidget);
    expect(find.text(LeadStrings.phoneEmptyError), findsOneWidget);
  });

  testWidgets('rejects a phone number that is not an Indian mobile', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, LeadStrings.phone),
      '12345',
    );
    await tester.tap(find.text(LeadStrings.save));
    await tester.pump();

    expect(find.text(LeadStrings.phoneInvalidError), findsOneWidget);
  });

  testWidgets('a rep is not offered Won or Lost', (tester) async {
    await pumpForm(tester);

    await tester.tap(find.byType(DropdownMenuFormField<LeadStatus>));
    await tester.pumpAndSettle();

    expect(find.text(LeadStrings.statusContacted), findsWidgets);
    expect(find.text(LeadStrings.statusWon), findsNothing);
    expect(find.text(LeadStrings.statusLost), findsNothing);
  });

  testWidgets('phone field stays above the keyboard', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await pumpForm(tester);
    final field = find.widgetWithText(TextFormField, LeadStrings.phone);

    await tester.showKeyboard(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(568.0 - 260.0));
  });

  testWidgets('opening the status menu closes the keyboard', (tester) async {
    await pumpForm(tester);
    await tester.showKeyboard(
      find.widgetWithText(TextFormField, LeadStrings.phone),
    );

    await tester.tap(find.byType(DropdownMenuFormField<LeadStatus>));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
