import 'package:flutter/material.dart';
import 'package:calendar_app/screens/calendar_dashboard.dart';

void main() {
  runApp(const UniversityApp());
}

class UniversityApp extends StatelessWidget {
  const UniversityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'University Events',

      theme: ThemeData(primarySwatch: Colors.blue),

      home: const CalendarDashboard(),
    );
  }
}
