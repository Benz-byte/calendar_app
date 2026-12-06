import 'package:flutter/material.dart';

class CalendarEvent {
  final String title;
  final String time;
  final DateTime startDate;
  final DateTime endDate;
  final Color color;

  const CalendarEvent({
    required this.title,
    required this.time,
    required this.startDate,
    required this.endDate,
    required this.color,
  });
}