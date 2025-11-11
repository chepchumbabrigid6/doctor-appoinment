// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class WeeklyAvailabilityEditor extends StatefulWidget {
  final Map<String, Map<String, String>> initialSchedule;
  final Future<void> Function(Map<String, Map<String, String>>) onSave;

  const WeeklyAvailabilityEditor({
    required this.initialSchedule,
    required this.onSave,
    super.key,
  });

  @override
  State<WeeklyAvailabilityEditor> createState() =>
      _WeeklyAvailabilityEditorState();
}

class _WeeklyAvailabilityEditorState extends State<WeeklyAvailabilityEditor> {
  late Map<String, Map<String, String>> schedule;

  @override
  void initState() {
    super.initState();
    schedule = Map.from(widget.initialSchedule);
  }

  Future<void> _pickTime(String day, String type) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null && mounted) {
      setState(() {
        schedule[day]?[type] = picked.format(context);
      });
      // Auto-save when time is picked
      widget.onSave(schedule);
    }
  }

  void _clearDaySchedule(String day) {
    if (mounted) {
      setState(() {
        schedule[day] = {'start': '', 'end': ''};
      });
      // Auto-save when cleared
      widget.onSave(schedule);
    }
  }

  bool _isDayScheduled(String day) {
    return schedule[day]?['start']?.isNotEmpty == true &&
        schedule[day]?['end']?.isNotEmpty == true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        for (final day in schedule.keys)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            color: isDark ? const Color(0xFF1a2a33) : const Color(0xFFE7EFF3),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Day header with delete button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        day,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      if (_isDayScheduled(day))
                        InkWell(
                          onTap: () => _clearDaySchedule(day),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.red,
                              size: 18,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Time selection buttons
                  Row(
                    children: [
                      // Start Time
                      Expanded(
                        child: _TimeButton(
                          label: 'Start',
                          time: schedule[day]?['start'],
                          onPressed: () => _pickTime(day, 'start'),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 10),

                      // End Time
                      Expanded(
                        child: _TimeButton(
                          label: 'End',
                          time: schedule[day]?['end'],
                          onPressed: () => _pickTime(day, 'end'),
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// Helper widget for time buttons
class _TimeButton extends StatelessWidget {
  final String label;
  final String? time;
  final VoidCallback onPressed;
  final bool isDark;

  const _TimeButton({
    required this.label,
    required this.time,
    required this.onPressed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final hasTime = time?.isNotEmpty == true;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: hasTime
            ? const Color(0xFF13a4ec)
            : (isDark ? Colors.grey[400] : Colors.grey[600]),
        side: BorderSide(
          color: hasTime
              ? const Color(0xFF13a4ec)
              : (isDark ? Colors.grey[600]! : Colors.grey[400]!),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: hasTime
                  ? const Color(0xFF13a4ec)
                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hasTime ? time! : 'Set Time',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}