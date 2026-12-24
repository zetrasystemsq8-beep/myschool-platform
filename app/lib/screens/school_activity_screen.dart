import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/setup_repository.dart';
import '../widgets/app_card.dart';
import '../widgets/async_list.dart';
import '../widgets/help.dart';

/// What has been happening in one school: when and what, never names or details.
class SchoolActivityScreen extends StatelessWidget {
  const SchoolActivityScreen({super.key, required this.schoolId, required this.schoolName});

  final String schoolId;
  final String schoolName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(schoolName),
        actions: const [
          HelpButton(
            title: 'School activity',
            steps: [
              'This is the recent activity of the school: what happened and when.',
              'It does not show names, scores or messages. Those stay private to the school.',
              'No activity for a long time can mean the school is not using the app.',
            ],
          ),
        ],
      ),
      body: AsyncList<ActivityRow>(
        load: () => SetupRepository.instance.schoolActivity(schoolId),
        emptyIcon: Icons.history,
        emptyTitle: 'No activity yet',
        emptyMessage: 'When the school starts using the app, what they do appears here.',
        itemBuilder: (_, a, __) => AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(Icons.circle, size: 10, color: cs.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  '${formatDate(a.createdAt)} ${formatTime(a.createdAt)}'
                  '${(a.actorRole ?? '').isEmpty ? '' : '  ·  by ${a.actorRole!.replaceAll('_', ' ')}'}',
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
