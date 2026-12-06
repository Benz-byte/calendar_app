import 'package:calendar_app/models/calendar_event.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReminderList extends StatelessWidget {
  const ReminderList({
    super.key,
    required this.events,
    required this.selectedDay,
  });

  final List<CalendarEvent> events;
  final DateTime selectedDay;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${selectedDay.day}',
              style: const TextStyle(
                fontSize: 35,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              DateFormat('EEEE').format(selectedDay),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        if (events.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('No events scheduled'),
          ),
        for (final event in events)
          Card(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            elevation: 0,
            color: Color.alphaBlend(
              event.color.withValues(alpha: 0.14),
              Theme.of(context).colorScheme.surface,
            ),
            child: ListTile(
              title: Text(event.title),
              subtitle: Text(event.time),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Tapped ${event.title}')),
                );
              },
            ),
          ),
      ],
    );
  }
}