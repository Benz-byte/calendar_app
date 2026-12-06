import 'package:flutter/material.dart';
import 'package:calendar_app/models/calendar_event.dart';

List<CalendarEvent> allReminders = [
  CalendarEvent(
    title: 'Study Flutter',
    color: Colors.red,
    time: '9:00 AM - 10:00 AM',
    startDate: DateTime(2026, 12, 2),
    endDate: DateTime(2026, 12, 4),
  ),
  CalendarEvent(
    title: 'aaStudy Flutter',
    color: Colors.red,
    time: '9:00 AM - 10:00 AM',
    startDate: DateTime(2026, 12, 2),
    endDate: DateTime(2026, 12, 4),
  ),
  CalendarEvent(
    title: 'Team meeting',
    color: Colors.blue,
    time: '9:00 AM - 10:00 AM',
    startDate: DateTime(2026, 12, 2),
    endDate: DateTime(2026, 12, 5),
  ),
  // one-day reminder example
  CalendarEvent(
    title: 'Dentist',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2026, 12, 10),
    endDate: DateTime(2026, 12, 10),
  ),
  CalendarEvent(
    title: 'aDentist',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 1),
  ),
  CalendarEvent(
    title: 'Dentidst',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 1),
  ),
  CalendarEvent(
    title: 'Dentiast',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 1),
  ),
  CalendarEvent(
    title: 'Dentsaiast',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 1),
  ),
  CalendarEvent(
    title: 'Dentsasasaiast',
    color: Colors.green,
    time: '2:00 PM - 3:00 PM',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 1),
  ),
];

void addEvent(CalendarEvent event) {
  allReminders.add(event);
}

List<CalendarEvent> eventsForDay(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);

  final events = allReminders.where((event) {
    final start = DateTime(
      event.startDate.year,
      event.startDate.month,
      event.startDate.day,
    );
    final end = DateTime(
      event.endDate.year,
      event.endDate.month,
      event.endDate.day,
    );

    return !d.isBefore(start) && !d.isAfter(end);
  }).toList();

  events.sort((a, b) {
    final lengthA = DateTime(a.endDate.year, a.endDate.month, a.endDate.day)
        .difference(
      DateTime(a.startDate.year, a.startDate.month, a.startDate.day),
    )
        .inDays;

    final lengthB = DateTime(b.endDate.year, b.endDate.month, b.endDate.day)
        .difference(
      DateTime(b.startDate.year, b.startDate.month, b.startDate.day),
    )
        .inDays;

    final byLength = lengthB.compareTo(lengthA);
    if (byLength != 0) return byLength;

    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });

  return events;
}
