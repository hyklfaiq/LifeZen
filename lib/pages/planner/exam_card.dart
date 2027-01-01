import 'package:flutter/material.dart';

import '../../app/candy.dart';
import '../../models/models.dart';
import '../../utils/app_helpers.dart';
import '../../utils/dates.dart';
import '../../widgets/blocks.dart';

/// Exam with an oversized countdown.
class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    required this.now,
    required this.onTap,
  });

  final Exam exam;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final past = exam.isPast(now);
    final days = daysBetween(now, exam.dateTime);

    return BlockCard(
      candy: past ? Candy.stone : Candy.sun,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 12, 18, 12),
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return Row(
          children: [
            SizedBox(
              width: 72,
              child: past || days == 0
                  ? Text(
                      past ? 'Done' : 'Today',
                      textAlign: TextAlign.center,
                      style: text.titleLarge,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(
                            '$days',
                            style: text.displaySmall?.copyWith(height: 1),
                          ),
                          Text(
                            days == 1 ? 'day' : 'days',
                            style: text.titleSmall,
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      formatExamTime(exam, now: now),
                      ?exam.venue,
                      if (exam.seat != null) 'Seat ${exam.seat}',
                    ].join(' • '),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
