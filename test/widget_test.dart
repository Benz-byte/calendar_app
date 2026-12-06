import 'package:calendar_app/main.dart';
import 'package:calendar_app/models/calendar_event.dart';
import 'package:calendar_app/screens/event_page.dart';
import 'package:calendar_app/services/event_store.dart';
import 'package:calendar_app/widgets/calendar.dart';
import 'package:calendar_app/widgets/reminder_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  testWidgets('test event form saves the picked date and opens its reminders', (
    tester,
  ) async {
    final originalEvents = allReminders.toList();
    addTearDown(
      () =>
          allReminders.removeWhere((event) => !originalEvents.contains(event)),
    );
    await _showDashboard(tester);

    final pager = find.byKey(const PageStorageKey('reminder-pages'));
    final initialDate = DateTime.utc(2027, 1, 10);
    final pickedDate = DateTime.utc(2027, 2, 15);
    tester
        .widget<PageView>(pager)
        .controller!
        .jumpToPage(initialDate.difference(Calendar.firstDay).inDays);
    await tester.pumpAndSettle();

    final addButton = find.widgetWithText(TextButton, 'Add test event');
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.byType(EventPage), findsOneWidget);
    expect(find.text('Date: January 10, 2027'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(allReminders, originalEvents);

    await tester.tap(addButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);

    await tester.tap(find.text('Date: January 10, 2027'));
    await tester.pumpAndSettle();
    final picker = find.byType(DatePickerDialog);
    final localizations = MaterialLocalizations.of(tester.element(picker));
    await tester.tap(find.byTooltip(localizations.nextMonthTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: picker, matching: find.text('15')));
    await tester.tap(find.text(localizations.okButtonLabel));
    await tester.pumpAndSettle();
    expect(find.text('Date: February 15, 2027'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Prototype event');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = allReminders.singleWhere(
      (event) => event.title == 'Prototype event',
    );
    expect(DateUtils.isSameDay(saved.startDate, pickedDate), isTrue);
    expect(DateUtils.isSameDay(saved.endDate, pickedDate), isTrue);
    expect(saved.time, 'All day');
    expect(find.text('Prototype event'), findsOneWidget);
    final table = find.byWidgetPredicate((widget) => widget is TableCalendar);
    _expectSelectedDay(tester, table, pickedDate);
    expect(
      find.descendant(
        of: find.byType(Calendar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == saved.color,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('compact month and week markers fit below the date label', (
    tester,
  ) async {
    final sixRowDay = DateTime.utc(2027, 1, 15);
    final fiveRowDay = DateTime.utc(2027, 2, 15);
    const markerColor = Color(0xff624bae);
    final events = [
      for (final day in [sixRowDay, fiveRowDay])
        for (var index = 0; index < 5; index++)
          CalendarEvent(
            title: 'Marker event $index',
            time: '9:00 AM',
            startDate: day,
            endDate: day,
            color: markerColor,
          ),
    ];
    allReminders.addAll(events);
    addTearDown(() => allReminders.removeWhere(events.contains));
    await _showDashboard(tester);

    final pager = tester.widget<PageView>(
      find.byKey(const PageStorageKey('reminder-pages')),
    );
    final calendar = find.byType(Calendar);
    final markers = find.descendant(
      of: calendar,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == markerColor,
      ),
    );

    for (final (day, count) in [(sixRowDay, 3), (fiveRowDay, 4)]) {
      pager.controller!.jumpToPage(day.difference(Calendar.firstDay).inDays);
      await tester.pumpAndSettle();

      expect(markers, findsNWidgets(count));
      final dateLabel = find.descendant(
        of: calendar,
        matching: find.text('15'),
      );
      expect(
        tester.getTopLeft(markers.first).dy -
            tester.getBottomLeft(dateLabel).dy,
        greaterThanOrEqualTo(2),
      );
    }

    pager.controller!.jumpToPage(
      sixRowDay.difference(Calendar.firstDay).inDays,
    );
    await tester.pumpAndSettle();
    await tester.fling(calendar, const Offset(0, -170), 1000);
    await tester.pumpAndSettle();

    expect(tester.getSize(calendar).height, Calendar.weekHeight);
    expect(markers, findsNWidgets(4));
  });

  testWidgets('a short calendar drag snaps back to its current layout', (
    tester,
  ) async {
    await _showDashboard(tester);
    final calendar = find.byType(Calendar);
    final initialHeight = tester.getSize(calendar).height;

    await tester.timedDrag(
      calendar,
      const Offset(0, -60),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(calendar).height, initialHeight);
  });

  testWidgets('starts in month view and swipes stop one layout at a time', (
    tester,
  ) async {
    await _showDashboard(tester);
    final calendar = find.byType(Calendar);
    final reminders = find.byType(ListView);
    final reminderPager = find.byKey(const PageStorageKey('reminder-pages'));
    final januaryDay = DateTime.utc(2027, 1, 8);
    tester
        .widget<PageView>(reminderPager)
        .controller!
        .jumpToPage(januaryDay.difference(Calendar.firstDay).inDays);
    await tester.pumpAndSettle();

    final tableFinder = find.byWidgetPredicate(
      (widget) => widget is TableCalendar,
    );
    final table = tester.widget<TableCalendar>(tableFinder);
    final reminderDay = tester
        .widget<ReminderList>(find.byType(ReminderList))
        .selectedDay;
    final monthHeight = tester.getSize(calendar).height;
    expect(table.calendarFormat, CalendarFormat.month);
    final reminderHeight = tester
        .getSize(find.byKey(const Key('reminder-panel')))
        .height;
    expect(monthHeight, closeTo((monthHeight + reminderHeight) * 0.40, 0.01));
    expect(
      table.rowHeight,
      closeTo((monthHeight - Calendar.weekdayHeight) / 6, 0.01),
    );

    Rect dateBox(String day) {
      final label = find.descendant(of: calendar, matching: find.text(day));
      return tester.getRect(
        find.ancestor(
          of: label,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(8),
          ),
        ),
      );
    }

    final selectedBox = dateBox('8');
    final nextBox = dateBox('9');
    final boxBelow = dateBox('15');
    expect(nextBox.width, closeTo(selectedBox.width, 0.01));
    expect(boxBelow.height, closeTo(selectedBox.height, 0.01));
    final horizontalGap = nextBox.left - selectedBox.right;
    final verticalGap = boxBelow.top - selectedBox.bottom;
    expect(horizontalGap, greaterThan(0));
    expect(verticalGap, greaterThan(0));
    expect(dateBox('16').left - boxBelow.right, closeTo(horizontalGap, 0.01));
    expect(dateBox('22').top - boxBelow.bottom, closeTo(verticalGap, 0.01));

    await tester.fling(calendar, const Offset(0, 180), 1400);
    await tester.pumpAndSettle();
    final expandedHeight = tester.getSize(calendar).height;
    expect(expandedHeight, greaterThan(monthHeight));
    expect(tester.getBottomLeft(calendar).dy, 728);
    expect(tester.getTopLeft(reminderPager).dy, 740);
    expect(tester.getSize(reminderPager).height, 0);
    expect(find.text('Add test event'), findsNothing);
    expect(
      tester.getSize(tableFinder).height,
      closeTo(expandedHeight - Calendar.weekdayHeight, 0.01),
    );

    await tester.fling(calendar, const Offset(0, -360), 1600);
    await tester.pumpAndSettle();
    expect(tester.getSize(calendar).height, monthHeight);
    expect(tester.getSize(reminderPager).height, greaterThan(0));
    expect(
      tester.widget<ReminderList>(find.byType(ReminderList)).selectedDay,
      reminderDay,
    );

    await tester.fling(reminders, const Offset(0, -360), 1600);
    await tester.pumpAndSettle();
    expect(tester.getSize(calendar).height, 68);

    await tester.timedDrag(
      reminders,
      const Offset(0, -160),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(calendar).height, 68);

    await tester.timedDrag(
      reminders,
      const Offset(0, 280),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(calendar).height, monthHeight);

    await tester.fling(calendar, const Offset(0, 180), 1400);
    await tester.pumpAndSettle();
    expect(tester.getSize(calendar).height, expandedHeight);
  });

  testWidgets('reminder swipes select exact dates across a month boundary', (
    tester,
  ) async {
    await _showDashboard(tester);
    final table = find.byWidgetPredicate((widget) => widget is TableCalendar);
    final reminderPager = find.byKey(const PageStorageKey('reminder-pages'));
    final initialFocus = tester.widget<TableCalendar>(table).focusedDay;
    final first = DateTime.utc(initialFocus.year, initialFocus.month);
    final previousDay = first.subtract(const Duration(days: 1));

    final dayOne = find
        .descendant(of: find.byType(Calendar), matching: find.text('1'))
        .hitTestable()
        .first;
    await tester.tap(dayOne);
    await tester.pumpAndSettle();
    _expectSelectedDay(tester, table, first);

    await tester.fling(reminderPager, const Offset(300, 0), 950);
    await tester.pumpAndSettle();
    _expectSelectedDay(tester, table, previousDay);

    await tester.fling(reminderPager, const Offset(-300, 0), 950);
    await tester.pumpAndSettle();
    _expectSelectedDay(tester, table, first);

    await tester.fling(reminderPager, const Offset(-300, 0), 950);
    await tester.pumpAndSettle();
    _expectSelectedDay(tester, table, first.add(const Duration(days: 1)));
  });

  testWidgets('following reminders does not slide or resize the calendar', (
    tester,
  ) async {
    await _showDashboard(tester);
    final table = find.byWidgetPredicate((widget) => widget is TableCalendar);
    final reminderPager = find.byKey(const PageStorageKey('reminder-pages'));
    final controller = tester.widget<PageView>(reminderPager).controller!;
    final march = DateTime.utc(2026, 3, 1);
    final february = DateTime.utc(2026, 2, 28);

    controller.jumpToPage(march.difference(Calendar.firstDay).inDays);
    await tester.pumpAndSettle();
    _expectSelectedDay(tester, table, march);
    final reminderTop = tester.getTopLeft(reminderPager).dy;
    final reminderContentTop = tester.getTopLeft(find.byType(ReminderList)).dy;

    void expectNoVerticalMotion() {
      expect(tester.getTopLeft(reminderPager).dy, reminderTop);
      for (final list in tester.widgetList<ReminderList>(
        find.byType(ReminderList),
      )) {
        expect(tester.getTopLeft(find.byWidget(list)).dy, reminderContentTop);
      }
    }

    Future<void> swipeAcrossBoundary(double direction, DateTime day) async {
      final gesture = await tester.startGesture(
        tester.getCenter(reminderPager),
      );
      for (var frame = 0; frame < 14; frame++) {
        await gesture.moveBy(Offset(direction * 24, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expectNoVerticalMotion();
      }
      await gesture.up();
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expectNoVerticalMotion();
      }
      await tester.pumpAndSettle();
      _expectSelectedDay(tester, table, day);
    }

    await swipeAcrossBoundary(1, february);
    await swipeAcrossBoundary(-1, march);
    expect(tester.widget<TableCalendar>(table).pageAnimationEnabled, isFalse);
  });
}

void _expectSelectedDay(WidgetTester tester, Finder table, DateTime day) {
  final calendar = tester.widget<TableCalendar>(table);
  final pager = tester.widget<PageView>(
    find.byKey(const PageStorageKey('reminder-pages')),
  );
  expect(calendar.selectedDayPredicate!(day), isTrue);
  expect(calendar.focusedDay.year, day.year);
  expect(calendar.focusedDay.month, day.month);
  expect(pager.controller!.page, day.difference(Calendar.firstDay).inDays);
  expect(
    find.byWidgetPredicate(
      (widget) =>
          widget is ReminderList &&
          DateUtils.isSameDay(widget.selectedDay, day),
    ),
    findsOneWidget,
  );
}

Future<void> _showDashboard(WidgetTester tester, {double height = 740}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(450, height);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(const UniversityApp());
  await tester.pumpAndSettle();
}
