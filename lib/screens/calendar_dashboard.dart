import 'package:calendar_app/widgets/full_calendar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:calendar_app/widgets/calendar_header.dart';

enum _DashboardView { reminders, month, expandedMonth }

class CalendarDashboard extends StatefulWidget {
  const CalendarDashboard({super.key});

  @override
  State<CalendarDashboard> createState() => _CalendarDashboardState();
}

class _CalendarDashboardState extends State<CalendarDashboard> {
  DateTime _currentMonth = DateTime.now();


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CalendarHeader(month: _currentMonth),
      body: FullCalendar(
        onMonthChanged: (date) {
          setState(() => _currentMonth = date);
        },
      ),
    );
  }
}
