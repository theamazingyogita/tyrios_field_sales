import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/lead.dart';
import '../../lead_strings.dart';
import 'status_chip.dart';

class LeadTile extends StatelessWidget {
  const LeadTile({
    super.key,
    required this.lead,
    required this.onTap,
    this.isPending = false,
  });

  final Lead lead;
  final VoidCallback onTap;
  final bool isPending;

  @override
  Widget build(BuildContext context) {
    final addedDate = DateFormat('d MMM yyyy').format(lead.createdAt.toLocal());

    return ListTile(
      onTap: onTap,
      title: Text(lead.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(lead.company, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(lead.phone),
          Text('${LeadStrings.addedOn} $addedDate'),
        ],
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPending) ...[
            const Tooltip(
              message: LeadStrings.pendingSync,
              child: Icon(Icons.cloud_upload_outlined),
            ),
            const SizedBox(width: 8),
          ],
          StatusChip(status: lead.status),
        ],
      ),
    );
  }
}
