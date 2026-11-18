String scheduleClock(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String scheduleStamp(DateTime time) {
  return '${time.month}/${time.day} ${scheduleClock(time)}';
}

String? scheduleWindow(DateTime? start, DateTime? end) {
  if (start == null) {
    return null;
  }
  if (end == null) {
    return scheduleStamp(start);
  }
  final sameDay = start.year == end.year && start.month == end.month && start.day == end.day;
  if (!sameDay) {
    return '${scheduleStamp(start)} ~ ${scheduleStamp(end)}';
  }
  return '${scheduleStamp(start)} ~ ${scheduleClock(end)}';
}

String remainingClock(DateTime until, DateTime now) {
  final duration = until.difference(now);
  final left = duration.isNegative ? Duration.zero : duration;
  final hours = left.inHours.toString().padLeft(2, '0');
  final minutes = left.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = left.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}
