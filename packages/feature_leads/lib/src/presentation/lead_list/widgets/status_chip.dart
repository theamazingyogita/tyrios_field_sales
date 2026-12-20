import 'package:flutter/material.dart';

import '../../../domain/lead.dart';
import '../../lead_strings.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  static const _labelWidth = 76.0;

  final LeadStatus status;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: SizedBox(
        width: MediaQuery.textScalerOf(context).scale(_labelWidth),
        child: Text(
          LeadStrings.statusLabel(status),
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
