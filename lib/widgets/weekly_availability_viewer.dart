import 'package:flutter/material.dart';

class WeeklyAvailabilityViewer extends StatelessWidget {
  final Map<String, Map<String, String>> schedule;

  const WeeklyAvailabilityViewer({required this.schedule, super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e293b) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        children: days.map((day) {
          final dayData = schedule[day] ?? {'startTime': '', 'endTime': ''};
          final start = dayData['startTime'] ?? '';
          final end = dayData['endTime'] ?? '';
          final hasAvailability = start.isNotEmpty && end.isNotEmpty;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: day == days.last
                    ? BorderSide.none
                    : BorderSide(
                  color: isDark
                      ? Colors.grey[700]!
                      : Colors.grey[300]!,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    day,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: hasAvailability
                      ? Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(Icons.access_time,
                          size: 16, color: const Color(0xFF13a4ec)),
                      const SizedBox(width: 6),
                      Text(
                        '$start - $end',
                        style: const TextStyle(
                          color: Color(0xFF13a4ec),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                      : Text(
                    'Not available',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
