import 'package:feature_leads/src/domain/lead.dart';
import 'package:feature_leads/src/presentation/lead_list/widgets/lead_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Lead leadWith(LeadStatus status) {
    return Lead(
      id: status.value,
      name: 'Ravi Kumar',
      company: 'Sri Ganesh Stores',
      phone: '9030824628',
      status: status,
      assignedTo: 'rep1',
      version: 2,
      createdAt: DateTime(2026, 12, 5),
      updatedAt: DateTime(2026, 12, 20),
    );
  }

  Future<void> pumpTiles(WidgetTester tester, List<LeadStatus> statuses) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final status in statuses)
                LeadTile(lead: leadWith(status), onTap: () {}),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('status chips are all the same size', (tester) async {
    await pumpTiles(tester, LeadStatus.values);

    final sizes = tester
        .widgetList(find.byType(Chip))
        .map((chip) => tester.getSize(find.byWidget(chip)))
        .toSet();

    expect(sizes, hasLength(1));
  });

  testWidgets('shows the date the lead was added, not last updated', (
    tester,
  ) async {
    await pumpTiles(tester, [LeadStatus.newLead]);

    expect(find.textContaining('Added 5 Dec 2026'), findsOneWidget);
    expect(find.textContaining('20 Dec 2026'), findsNothing);
  });
}
