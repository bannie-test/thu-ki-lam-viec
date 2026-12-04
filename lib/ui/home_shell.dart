import 'package:flutter/material.dart';
import '../app.dart';
import '../core/format.dart';
import 'address_form.dart';
import 'alarm_page.dart';
import 'calendar_page.dart';
import 'nature/decor.dart';
import 'categories_page.dart';
import 'settings_page.dart';
import 'task_editor.dart';
import 'today_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int tab = 0;
  final selectedDay = ValueNotifier<DateTime>(dateOnly(DateTime.now()));
  Listenable? _events;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final r = Services.of(context).reminders;
      _events = r.events..addListener(_onAlarm);
      await _welcome();
      _onAlarm(); // the app may have been opened by a reminder
    });
  }

  /// A reminder was tapped, rang on the lock screen, or one of its buttons
  /// ("Đã xong", "Nhắc lại sau") was pressed.
  Future<void> _onAlarm() async {
    if (!mounted) return;
    final s = Services.of(context);
    final e = s.reminders.events.value;
    if (e == null) return;
    s.reminders.events.value = null;
    final t = s.store.taskById(e.taskId);
    if (t == null) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (e.action) {
      case 'done':
        await s.store.setDone(t, e.day, true);
        messenger.showSnackBar(
          SnackBar(content: Text('Đã đánh dấu xong "${t.title}"')),
        );
      case 'snooze':
        final at = DateTime.now().add(
          Duration(minutes: s.store.settings.snoozeMinutes),
        );
        await s.store.snooze(t, e.day, at);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Sẽ nhắc lại lúc ${clock(at.hour * 60 + at.minute)}'),
          ),
        );
      default:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => AlarmPage(
              task: t,
              day: e.day,
              notificationId: e.notificationId,
            ),
          ),
        );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _events?.removeListener(_onAlarm);
    selectedDay.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final s = Services.of(context);
      setState(() {}); // a new day may have started
      s.reminders.rebuild(s.store);
    }
  }

  Future<void> _welcome() async {
    final s = Services.of(context);
    if (s.store.onboarded) {
      await s.reminders.rebuild(s.store);
      return;
    }
    final a = await askAddress(
      context,
      s.store.settings.address,
      firstRun: true,
    );
    if (a != null) {
      s.store.settings
        ..name = a.name
        ..selfPronoun = a.self;
    }
    await s.store.finishOnboarding();
    try {
      await s.reminders.requestPermissions();
    } catch (_) {}
    await s.reminders.rebuild(s.store);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayPage(onOpenCalendar: () => setState(() => tab = 1)),
      CalendarPage(selected: selectedDay),
      const CategoriesPage(),
    ];
    final a = Services.of(context).store.settings.address;
    final titles = [
      a.hasName ? 'Việc của ${a.You}' : 'Sổ việc',
      'Lịch âm dương',
      'Nhóm việc',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[tab]),
        actions: [
          IconButton(
            tooltip: 'Cài đặt',
            iconSize: 30,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: NatureBackdrop(
          child: IndexedStack(index: tab, children: pages),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add',
        onPressed: () => openTaskEditor(
          context,
          initialDate: tab == 1 ? selectedDay.value : null,
        ),
        icon: const Icon(Icons.add_rounded, size: 30),
        label: const Text('Thêm việc'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined, size: 28),
            selectedIcon: Icon(Icons.wb_sunny_rounded, size: 28),
            label: 'Hôm nay',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined, size: 28),
            selectedIcon: Icon(Icons.calendar_month_rounded, size: 28),
            label: 'Lịch',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined, size: 28),
            selectedIcon: Icon(Icons.eco_rounded, size: 28),
            label: 'Nhóm việc',
          ),
        ],
      ),
    );
  }
}
