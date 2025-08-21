import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../data/notes_repository.dart';
import '../domain/note.dart';
import 'package:go_router/go_router.dart';

final _notesProvider = FutureProvider.autoDispose<List<Note>>(
      (ref) => NotesRepository.instance.getAll(limit: 5000),
);

class NotesCalendarPage extends ConsumerStatefulWidget {
  const NotesCalendarPage({super.key});
  @override
  ConsumerState<NotesCalendarPage> createState() => _NotesCalendarPageState();
}

class _NotesCalendarPageState extends ConsumerState<NotesCalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(_notesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendario de Notas')),
      body: notesAsync.when(
        data: (notes) {
          final events = <DateTime, List<Note>>{};
          for (final n in notes) {
            if (n.dueDate == null) continue;
            final day = DateTime(n.dueDate!.year, n.dueDate!.month, n.dueDate!.day);
            events.putIfAbsent(day, () => []).add(n);
          }

          final selected = _selectedDay == null
              ? const <Note>[]
              : (events[DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day)] ?? []);

          return Column(
            children: [
              TableCalendar<Note>(
                firstDay: DateTime(DateTime.now().year - 1),
                lastDay: DateTime(DateTime.now().year + 2),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
                eventLoader: (day) {
                  final key = DateTime(day.year, day.month, day.day);
                  return events[key] ?? const [];
                },
                onDaySelected: (sel, foc) {
                  setState(() {
                    _selectedDay = sel;
                    _focusedDay = foc;
                  });
                },
                calendarStyle: const CalendarStyle(
                  markerDecoration: BoxDecoration(color: Colors.teal, shape: BoxShape.circle),
                ),
              ),
              const Divider(height: 0),
              Expanded(
                child: selected.isEmpty
                    ? const Center(child: Text('Sin notas para este día'))
                    : ListView.separated(
                  itemCount: selected.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (_, i) {
                    final n = selected[i];
                    return ListTile(
                      title: Text(n.title),
                      subtitle: Text(n.description ?? ''),
                      trailing: Icon(n.completed ? Icons.check_circle : Icons.radio_button_unchecked),
                      onTap: () async {
                        final res = await context.push('/edit?id=${n.id}');
                        if (res == true) ref.invalidate(_notesProvider);
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final res = await context.push('/edit');
          if (res == true) ref.invalidate(_notesProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
