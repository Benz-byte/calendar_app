import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:calendar_app/models/calendar_event.dart';
import 'package:calendar_app/services/event_store.dart';

class Calendar extends StatefulWidget {
  static const double weekdayHeight = 16;
  static const double weekRowHeight = 52;
  static const double weekHeight = weekdayHeight + weekRowHeight;
  static const double monthGridHeight = 6 * weekRowHeight;
  static const double expandedGridHeight = 5 * 130;

  static final DateTime firstDay = DateTime.utc(2020, 1, 1);
  static final DateTime lastDay = DateTime.utc(2035, 12, 31);

  final DateTime? selectedDay;
  final double monthHeight;
  final double expandedHeight;
  final ValueChanged<DateTime>? onMonthChanged;
  final ValueChanged<DateTime>? onSelectedDayChanged;

  const Calendar({
    super.key,
    this.selectedDay,
    this.monthHeight = weekdayHeight + monthGridHeight,
    this.expandedHeight = weekdayHeight + expandedGridHeight,
    this.onMonthChanged,
    this.onSelectedDayChanged,
  });

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  static const double _cellGutter = 3;
  static const double _cellTopPadding = 3;
  static const double _cellBottomPadding = 2;
  static const double _dateLabelHeight = 16;
  static const double _barVerticalMargin = 1.4;

  late DateTime focusedDay = widget.selectedDay ?? DateTime.now();
  late DateTime selectedDay = focusedDay;
  DateTime? _pendingPageSelection;
  bool _animatePageChange = true;

  bool _isSameMonth(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }

  @override
  void didUpdateWidget(covariant Calendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final day = widget.selectedDay;
    if (day == null ||
        isSameDay(day, oldWidget.selectedDay) ||
        isSameDay(day, selectedDay)) {
      return;
    }

    // An outside tap and a reminder swipe both select an exact date.
    _pendingPageSelection = _isSameMonth(day, focusedDay) ? null : day;
    _animatePageChange = false;
    selectedDay = day;
    focusedDay = day;
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  double _barHeight(double expand) => _lerp(4.5, 14.0, expand);

  Color lightColor(Color color) {
    return Color.lerp(color, Colors.white, 0.75)!;
  }

  int get _weekCount {
    final first = DateTime(focusedDay.year, focusedDay.month, 1);
    final days = DateTime(focusedDay.year, focusedDay.month + 1, 0).day;
    return (days + first.weekday % 7 + 6) ~/ 7;
  }

  void onAddEvent(DateTime day) {
    debugPrint('Add event for ${DateFormat('MMMM dd, yyyy').format(day)}');
  }

  void showReminders(DateTime day) {
    final events = eventsForDay(day);

    if (events.isEmpty) return;

    showDialog(
      barrierDismissible: true,
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(DateFormat('MMMM dd, yyyy').format(day)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: events.length,
              itemBuilder: (context, index) {
                final event = events[index];

                return ListTile(
                  title: Text(event.title),
                  subtitle: Text(event.time),
                  leading: CircleAvatar(
                    backgroundColor: event.color,
                    radius: 6,
                  ),
                  onTap: () {
                    //sudli logic pakadto details page
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onAddEvent(day);
              },
              child: const Text('Add event'), //islan tsura ka button
            ),
          ],
        );
      },
    );
  }

  Widget lines(
    DateTime day, {
    required int maxBars,
    required double expand,
    required double markerScale,
    bool isOutside = false,
  }) {
    final events = eventsForDay(day);
    final visibleEvents = events.take(maxBars).toList();
    final remaining = events.length - visibleEvents.length;

    final e = expand;
    final barHeight = _barHeight(e) * markerScale;
    final textOpacity = ((e - 0.4) / 0.6).clamp(0.0, 1.0).toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...visibleEvents.map((event) {
          return Container(
            width: double.infinity,
            height: barHeight,
            margin: EdgeInsets.symmetric(
              horizontal: 1.5,
              vertical: _barVerticalMargin * markerScale,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: isOutside
                  ? Color.lerp(event.color, Colors.white, 0.4)!
                  : event.color,
              borderRadius: BorderRadius.circular(5),
            ),
            child: textOpacity > 0
                ? Opacity(
                    opacity: textOpacity,
                    child: Text(
                      event.title,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 8, color: Colors.white),
                    ),
                  )
                : null,
          );
        }),
        if (remaining > 0 && e > 0)
          SizedBox(
            height: 12 * e,
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                child: Opacity(
                  opacity: e,
                  child: Text(
                    '+$remaining',
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dateLabel(
    DateTime day, {
    required bool isToday,
    required bool isOutside,
    required double markerGap,
  }) {
    final label = Text(
      '${day.day}',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: isToday
            ? Colors.white
            : (isOutside ? Colors.grey.shade400 : null),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: markerGap),
      child: SizedBox(
        height: _dateLabelHeight,
        child: Center(
          child: isToday
              ? Container(
                  width: _dateLabelHeight,
                  height: _dateLabelHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isOutside ? Colors.grey.shade500 : Colors.black,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: label,
                )
              : label,
        ),
      ),
    );
  }

  Widget dateBox(
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
    required int maxBars,
    required double expand,
    required double markerGap,
    required double markerScale,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: eventsForDay(day).isNotEmpty
            ? lightColor(eventsForDay(day).first.color)
            : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
      foregroundDecoration: isSelected
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black, width: 1.0),
            )
          : null,
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(
          top: _cellTopPadding,
          bottom: _cellBottomPadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            _dateLabel(
              day,
              isToday: isToday,
              isOutside: false,
              markerGap: markerGap,
            ),
            lines(
              day,
              maxBars: maxBars,
              expand: expand,
              markerScale: markerScale,
            ),
          ],
        ),
      ),
    );
  }

  Widget outsideDateBox(
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
    required int maxBars,
    required double expand,
    required double markerGap,
    required double markerScale,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: eventsForDay(day).isNotEmpty
            ? lightColor(eventsForDay(day).first.color)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      foregroundDecoration: isSelected
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black, width: 1.0),
            )
          : null,
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(
          top: _cellTopPadding,
          bottom: _cellBottomPadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            _dateLabel(
              day,
              isToday: isToday,
              isOutside: true,
              markerGap: markerGap,
            ),
            lines(
              day,
              maxBars: maxBars,
              expand: expand,
              markerScale: markerScale,
              isOutside: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekdayRow() {
    return SizedBox(
      height: Calendar.weekdayHeight,
      child: Row(
        children: List.generate(7, (i) {
          final label = DateFormat.E().format(DateTime(2023, 1, 1 + i));
          return Expanded(
            child: Center(
              child: Text(label, style: const TextStyle(fontSize: 12)),
            ),
          );
        }),
      ),
    );
  }

  String getMonth(DateTime date) {
    return DateFormat.MMMM().format(date);
  }

  String getDay(DateTime? date) {
    return date?.day.toString() ?? '';
  }

  String getFullDate(DateTime date) {
    return DateFormat('MMMM dd, yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridHeight = constraints.maxHeight - Calendar.weekdayHeight;
        final monthHeight = widget.monthHeight - Calendar.weekdayHeight;
        final expansionRange = widget.expandedHeight - widget.monthHeight;

        final monthProgress = monthHeight > Calendar.weekRowHeight
            ? ((gridHeight - Calendar.weekRowHeight) /
                      (monthHeight - Calendar.weekRowHeight))
                  .clamp(0.0, 1.0)
                  .toDouble()
            : 0.0;
        final expand = expansionRange > 0
            ? ((gridHeight - monthHeight) / expansionRange)
                  .clamp(0.0, 1.0)
                  .toDouble()
            : 0.0;

        final weekMode = gridHeight <= Calendar.weekRowHeight + 0.5;
        final rowHeight = gridHeight > monthHeight
            ? gridHeight / _weekCount
            : _lerp(
                Calendar.weekRowHeight,
                monthHeight / _weekCount,
                monthProgress,
              );

        final firstOfMonth = DateTime(focusedDay.year, focusedDay.month);
        final focusedRow = (firstOfMonth.weekday % 7 + focusedDay.day - 1) ~/ 7;
        final maxShift = (_weekCount * rowHeight - gridHeight)
            .clamp(0.0, double.infinity)
            .toDouble();
        final shiftUp = weekMode
            ? 0.0
            : (focusedRow * rowHeight * (1 - monthProgress))
                  .clamp(0.0, maxShift)
                  .toDouble();

        return Column(
          children: [
            _weekdayRow(),
            Expanded(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(0, -shiftUp),
                    child: _buildTable(
                      rowHeight: rowHeight,
                      weekMode: weekMode,
                      expand: expand,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTable({
    required double rowHeight,
    required bool weekMode,
    required double expand,
  }) {
    final boxSize = rowHeight - _cellGutter;
    final compactLimit = !weekMode && _weekCount == 6 ? 3 : 4;
    final extraBottomSpace = weekMode ? 3.0 : 0.0;
    final dateSpace =
        _cellTopPadding + _dateLabelHeight + _cellBottomPadding + extraBottomSpace;
    final compactBarSpace = _barHeight(0) + 2 * _barVerticalMargin;
    final preferredGap = _lerp(8.0, 3.0, expand);
    final markerGap = (boxSize - dateSpace - compactLimit * compactBarSpace)
        .clamp(2.0, preferredGap)
        .toDouble();
    final markerSpace = boxSize - dateSpace - markerGap;
    // Fit the compact markers first, then restore full-size title bars as the grid expands.
    final compactScale = (markerSpace / (compactLimit * compactBarSpace))
        .clamp(0.4, 1.0)
        .toDouble();
    final markerScale = _lerp(compactScale, 1, expand);
    final barSpace =
        (_barHeight(expand) + 2 * _barVerticalMargin) * markerScale;
    final fits = ((markerSpace - 12 * expand) / barSpace + 1e-9).floor();
    final maxBars = fits.clamp(0, expand >= 0.5 ? 5 : compactLimit).toInt();

    bool isOutsideMonth(DateTime day, DateTime pageDate) {
      return day.month != pageDate.month || day.year != pageDate.year;
    }

    Widget buildCell(
      DateTime day, {
      bool isOutside = false,
      bool isToday = false,
      bool isSelected = false,
    }) {
      final cell = isOutside
          ? outsideDateBox(
              day,
              isToday: isToday,
              isSelected: isSelected,
              maxBars: maxBars,
              expand: expand,
              markerGap: markerGap,
              markerScale: markerScale,
            )
          : dateBox(
              day,
              isToday: isToday,
              isSelected: isSelected,
              maxBars: maxBars,
              expand: expand,
              markerGap: markerGap,
              markerScale: markerScale,
            );

      return Padding(
        padding: const EdgeInsets.all(_cellGutter / 2),
        child: SizedBox.expand(child: cell),
      );
    }

    return TableCalendar<CalendarEvent>(
      firstDay: Calendar.firstDay,
      lastDay: Calendar.lastDay,
      focusedDay: focusedDay,
      rowHeight: rowHeight,
      startingDayOfWeek: StartingDayOfWeek.sunday,
      calendarFormat: weekMode ? CalendarFormat.week : CalendarFormat.month,
      pageJumpingEnabled: true,
      pageAnimationEnabled: _animatePageChange,
      availableGestures: AvailableGestures.horizontalSwipe,
      // A zero duration completes synchronously inside TableCalendar's layout.
      formatAnimationDuration: const Duration(milliseconds: 1),
      headerVisible: false,
      daysOfWeekVisible: false,
      shouldFillViewport: false,
      calendarStyle: const CalendarStyle(
        outsideDecoration: BoxDecoration(color: Colors.transparent),
        defaultDecoration: BoxDecoration(color: Colors.transparent),
        todayDecoration: BoxDecoration(color: Colors.transparent),
        selectedDecoration: BoxDecoration(color: Colors.transparent),
      ),
      selectedDayPredicate: (day) => isSameDay(day, selectedDay),
      onDaySelected: (selected, focused) {
        final wasAlreadySelected = isSameDay(selectedDay, selected);
        final movesToAnotherMonth =
            !weekMode && !_isSameMonth(selected, focusedDay);

        setState(() {
          _pendingPageSelection = movesToAnotherMonth ? selected : null;
          _animatePageChange = true;
          selectedDay = selected;
          focusedDay = focused;
        });
        widget.onSelectedDayChanged?.call(selected);
        widget.onMonthChanged?.call(focused);
        if (expand <= 0.5) return;

        if (eventsForDay(selected).isNotEmpty) {
          showReminders(selected);
        } else if (wasAlreadySelected) {
          onAddEvent(selected);
        }
      },
      onPageChanged: (focused) {
        final today = DateTime.now();
        final pendingDay = _pendingPageSelection;
        final preserveSelection =
            pendingDay != null && _isSameMonth(pendingDay, focused);
        final nextSelectedDay = !weekMode && !preserveSelection
            ? DateTime.utc(
                focused.year,
                focused.month,
                _isSameMonth(focused, today) ? today.day : 1,
              )
            : null;

        setState(() {
          _pendingPageSelection = null;
          focusedDay = preserveSelection ? pendingDay : focused;

          if (nextSelectedDay != null) {
            selectedDay = nextSelectedDay;
          }
        });

        if (nextSelectedDay != null) {
          widget.onSelectedDayChanged?.call(nextSelectedDay);
        }

        widget.onMonthChanged?.call(focused);
      },
      calendarBuilders: CalendarBuilders<CalendarEvent>(
        defaultBuilder: (_, day, _) => buildCell(day),
        todayBuilder: (_, day, pageDate) => buildCell(
          day,
          isOutside: isOutsideMonth(day, pageDate),
          isToday: true,
        ),
        selectedBuilder: (_, day, pageDate) => buildCell(
          day,
          isOutside: isOutsideMonth(day, pageDate),
          isToday: isSameDay(day, DateTime.now()),
          isSelected: true,
        ),
        outsideBuilder: (_, day, _) => buildCell(
          day,
          isOutside: true,
          isToday: isSameDay(day, DateTime.now()),
        ),
      ),
    );
  }
}
