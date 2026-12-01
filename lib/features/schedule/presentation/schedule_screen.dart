import 'package:flutter/material.dart';

/// Placeholder for the Schedule tab (calendar, bookings, reminders).
/// Owner: whoever takes the schedule feature area.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  static const path = '/schedule';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule')),
      body: const Center(child: Text('Schedule — bookings & reminders (coming soon)')),
    );
  }
}
