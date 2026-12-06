import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CalendarHeader extends StatelessWidget implements PreferredSizeWidget {
  const CalendarHeader({super.key, required this.month});

  final DateTime month;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          ElevatedButton(
            onPressed: () {},
            child: const Text('CPU CALENDAR'),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              DateFormat('MMMM').format(month),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}