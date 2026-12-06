import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:calendar_app/models/calendar_event.dart';
import 'package:calendar_app/screens/event_page.dart';
import 'package:calendar_app/services/event_store.dart';
import 'package:calendar_app/widgets/calendar.dart';
import 'package:calendar_app/widgets/reminder_list.dart';
import 'package:flutter/material.dart';

enum _DashboardView { reminders, month, expandedMonth }

class FullCalendar extends StatefulWidget {
  const FullCalendar({super.key, this.onMonthChanged});

  final ValueChanged<DateTime>? onMonthChanged;

  @override
  State<FullCalendar> createState() => _FullCalendarState();
}

class _FullCalendarState extends State<FullCalendar>
    with SingleTickerProviderStateMixin {
  static const double _weekHeight = Calendar.weekHeight;
  static const double _flingVelocity = 300;
  static const double _sectionGap = 10;
  static const double _expandedBottomPadding = 12;
  late final PageController _reminderPageController;

  final ScrollController _reminderController = ScrollController();
  late final AnimationController _resizeAnimation;
  DateTime _currentMonth = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  _DashboardView _view = _DashboardView.month;
  double? _dragDistance;
  double _dragProgress = 0;
  bool _resizingFromList = false;
  bool _listDragStartedAtTop = false;

  int _pageForDay(DateTime day) {
    final dateOnly = DateTime.utc(day.year, day.month, day.day);
    return dateOnly.difference(Calendar.firstDay).inDays;
  }

  DateTime _dayForPage(int page) {
    return Calendar.firstDay.add(Duration(days: page));
  }

  void _onCalendarMonthChanged(DateTime day) {
    if (_currentMonth.year == day.year && _currentMonth.month == day.month) {
      return;
    }

    setState(() => _currentMonth = day);
    widget.onMonthChanged?.call(day);
  }

  void _onCalendarDaySelected(DateTime day) {
    final page = _pageForDay(day);
    if (page == _pageForDay(_selectedDay)) return;

    setState(() => _selectedDay = day);
    _jumpReminderToPage(page);
  }

  void _jumpReminderToPage(int page) {
    if (_reminderPageController.hasClients) {
      _reminderPageController.jumpToPage(page);
    }
  }

  void _onReminderPageChanged(int page) {
    if (page == _pageForDay(_selectedDay)) return;

    final day = _dayForPage(page);
    setState(() => _selectedDay = day);
    _onCalendarMonthChanged(day);
  }

  Future<void> _openTestEventPage() async {
    final event = await Navigator.of(context).push<CalendarEvent>(
      MaterialPageRoute<CalendarEvent>(
        builder: (_) => EventPage(
          initialDate: _selectedDay,
          firstDate: Calendar.firstDay,
          lastDate: Calendar.lastDay,
        ),
      ),
    );
    if (!mounted || event == null) return;

    setState(() {
      addEvent(event);
      _selectedDay = event.startDate;
    });
    _jumpReminderToPage(_pageForDay(event.startDate));
    _onCalendarMonthChanged(event.startDate);
  }

  @override
  void initState() {
    super.initState();

    _reminderPageController = PageController(
      initialPage: _pageForDay(_selectedDay),
    );

    _resizeAnimation = AnimationController(
      vsync: this,
      upperBound: _DashboardView.expandedMonth.index.toDouble(),
      value: _view.index.toDouble(),
    );
  }

  @override
  void dispose() {
    _resizeAnimation.dispose();
    _reminderController.dispose();
    _reminderPageController.dispose();
    super.dispose();
  }

  _DashboardView _destination(double direction) {
    if (direction < 0) {
      return _view == _DashboardView.expandedMonth
          ? _DashboardView.month
          : _DashboardView.reminders;
    }
    return switch (_view) {
      _DashboardView.reminders => _DashboardView.month,
      _DashboardView.month ||
      _DashboardView.expandedMonth => _DashboardView.expandedMonth,
    };
  }

  double _heightAt(double progress, double monthHeight, double expandedHeight) {
    return progress <= 1
        ? lerpDouble(_weekHeight, monthHeight, progress)!
        : lerpDouble(monthHeight, expandedHeight, progress - 1)!;
  }

  void _startResize({required bool fromList}) {
    if (_resizeAnimation.isAnimating || _dragDistance != null) return;

    _dragDistance = 0;
    _dragProgress = 0;
    _resizingFromList = fromList;
  }

  void _resizeBy(
    double delta,
    double monthHeight,
    double expandedHeight, {
    required bool fromList,
  }) {
    final previousDistance = _dragDistance;
    if (previousDistance == null || _resizingFromList != fromList) return;

    final distance = previousDistance + delta;
    _dragDistance = distance;
    final start = _view.index.toDouble();
    final end = _destination(distance).index.toDouble();
    final startHeight = _heightAt(start, monthHeight, expandedHeight);
    final endHeight = _heightAt(end, monthHeight, expandedHeight);
    final travel = (endHeight - startHeight).abs();
    if (travel == 0) {
      _dragProgress = 0;
      _resizeAnimation.value = start;
      return;
    }

    // Limit this drag to one destination, even if the finger travels farther.
    _dragProgress = math.min(distance.abs() / travel, 1);
    final height = lerpDouble(startHeight, endHeight, _dragProgress)!;
    _resizeAnimation.value = height <= monthHeight
        ? (height - _weekHeight) / (monthHeight - _weekHeight)
        : 1 + (height - monthHeight) / (expandedHeight - monthHeight);
  }

  void _finishResize({
    required bool fromList,
    double velocity = 0,
    bool cancelled = false,
  }) {
    final distance = _dragDistance;
    if (distance == null || _resizingFromList != fromList) return;
    _dragDistance = null;

    final fling = velocity.abs() >= _flingVelocity;
    final target = _destination(fling ? velocity : distance);
    final destination = !cancelled && (fling || _dragProgress >= 0.5)
        ? target
        : _view;

    _resizeAnimation
        .animateTo(
          destination.index.toDouble(),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        )
        .then((_) {
          if (mounted && _view != destination) {
            setState(() => _view = destination);
          }
        });
  }

  bool _onReminderScroll(
    ScrollNotification notification,
    double monthHeight,
    double expandedHeight,
  ) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical ||
        _view != _DashboardView.reminders ||
        monthHeight == _weekHeight) {
      return false;
    }

    if (notification is ScrollStartNotification) {
      _listDragStartedAtTop =
          notification.dragDetails != null &&
          notification.metrics.extentBefore <= 0.5;
    } else if (notification is OverscrollNotification &&
        _listDragStartedAtTop &&
        notification.dragDetails != null &&
        notification.overscroll < 0) {
      _startResize(fromList: true);
      _resizeBy(
        -notification.overscroll,
        monthHeight,
        expandedHeight,
        fromList: true,
      );
    } else if (notification is ScrollUpdateNotification &&
        (notification.scrollDelta ?? 0) > 0) {
      // The gesture moved into the list, so it now only scrolls reminders.
      _listDragStartedAtTop = false;
      _finishResize(fromList: true, cancelled: true);
    } else if (notification is ScrollEndNotification) {
      _listDragStartedAtTop = false;
      _finishResize(
        fromList: true,
        velocity: notification.dragDetails?.primaryVelocity ?? 0,
      );
    }
    return false;
  }

  Widget _buildReminderPages(
    double monthHeight,
    double expandedHeight,
    bool canScrollReminders,
  ) {
    return PageView.builder(
      key: const PageStorageKey('reminder-pages'),
      controller: _reminderPageController,
      itemCount: _pageForDay(Calendar.lastDay) + 1,
      onPageChanged: _onReminderPageChanged,
      itemBuilder: (context, page) {
        final day = _dayForPage(page);

        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (page != _pageForDay(_selectedDay)) return false;

            return _onReminderScroll(notification, monthHeight, expandedHeight);
          },
          child: ListView(
            key: PageStorageKey<int>(page),
            primary: false,
            controller: page == _pageForDay(_selectedDay)
                ? _reminderController
                : null,
            physics: canScrollReminders
                ? const ClampingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  )
                : const NeverScrollableScrollPhysics(),
            children: [
              ReminderList(events: eventsForDay(day), selectedDay: day),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 100) {
            return const SizedBox.shrink();
          }

          // Leave enough height for all six rows in the smallest month grid.
          const minimumMonthHeight = Calendar.weekdayHeight + 6 * 36;
          final calendarTargetHeight =
              (constraints.maxHeight - _sectionGap) * 0.40;
          final monthHeight = calendarTargetHeight >= minimumMonthHeight
              ? calendarTargetHeight
              : _weekHeight;
          final expandedHeight = monthHeight == _weekHeight
              ? _weekHeight
              : constraints.maxHeight;
          final calendarCanResize = monthHeight > _weekHeight;
          final canScrollReminders =
              _view == _DashboardView.reminders || !calendarCanResize;
          final reminderPages = _buildReminderPages(
            monthHeight,
            expandedHeight,
            canScrollReminders,
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: calendarCanResize
                ? (_) {
                    if (_view != _DashboardView.reminders ||
                        _reminderController.positions.every(
                          (position) => position.extentBefore <= 0.5,
                        )) {
                      _startResize(fromList: false);
                    }
                  }
                : null,
            onVerticalDragUpdate: (details) => _resizeBy(
              details.delta.dy,
              monthHeight,
              expandedHeight,
              fromList: false,
            ),
            onVerticalDragEnd: (details) => _finishResize(
              fromList: false,
              velocity: details.primaryVelocity ?? 0,
            ),
            onVerticalDragCancel: () =>
                _finishResize(fromList: false, cancelled: true),
            child: Column(
              children: [
                AnimatedBuilder(
                  animation: _resizeAnimation,
                  builder: (context, child) {
                    final calendarHeight = _heightAt(
                      _resizeAnimation.value,
                      monthHeight,
                      expandedHeight,
                    );
                    final reminderGap = (constraints.maxHeight - calendarHeight)
                        .clamp(0.0, _sectionGap)
                        .toDouble();

                    final bottomPadding =
                        _expandedBottomPadding *
                        (_resizeAnimation.value - _DashboardView.month.index)
                            .clamp(0.0, 1.0);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: calendarHeight,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: bottomPadding),
                            child: child,
                          ),
                        ),
                        SizedBox(height: reminderGap),
                      ],
                    );
                  },
                  child: Calendar(
                    selectedDay: _selectedDay,
                    monthHeight: monthHeight,
                    expandedHeight: calendarCanResize
                        ? expandedHeight - _expandedBottomPadding
                        : expandedHeight,
                    onMonthChanged: _onCalendarMonthChanged,
                    onSelectedDayChanged: _onCalendarDaySelected,
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const buttonHeight = 48.0;
                      final bottomInset = MediaQuery.paddingOf(context).bottom;

                      return Column(
                        key: const Key('reminder-panel'),
                        children: [
                          Expanded(child: reminderPages),
                          if (constraints.maxHeight >=
                              buttonHeight + bottomInset + 16)
                            SafeArea(
                              top: false,
                              child: SizedBox(
                                height: buttonHeight,
                                child: Center(
                                  child: TextButton(
                                    onPressed: _openTestEventPage,
                                    child: const Text('Add'),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
