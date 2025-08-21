import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/notes_repository.dart';
import '../../../shared/services/image_provider_x.dart';
import '../domain/note.dart';

enum StatusFilter { all, pending, completed }

@immutable
class FilterParams {
  final String? query;
  final StatusFilter status;
  final DateTime? day; // solo nos interesa el “día”, no la hora

  const FilterParams({this.query, this.status = StatusFilter.all, this.day});

  // Igualdad por valor (¡importante para Riverpod family!)
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FilterParams) return false;
    final sameDay = (day == null && other.day == null) ||
        (day != null &&
            other.day != null &&
            day!.year == other.day!.year &&
            day!.month == other.day!.month &&
            day!.day == other.day!.day);
    return other.query == query &&
        other.status == status &&
        sameDay;
  }

  @override
  int get hashCode =>
      Object.hash(query, status, day?.year, day?.month, day?.day);

  FilterParams copyWith({String? query, StatusFilter? status, DateTime? day}) {
    return FilterParams(
      query: query ?? this.query,
      status: status ?? this.status,
      day: day ?? this.day,
    );
  }
}


// Provider con filtros
final _notesProvider = FutureProvider.autoDispose
    .family<List<Note>, FilterParams>(
      (ref, params) => NotesRepository.instance.getAll(
        query: params.query,
        completed: params.status == StatusFilter.all
            ? null
            : (params.status == StatusFilter.completed),
        day: params.day,
      ),
    );

class NotesHomePage extends ConsumerStatefulWidget {
  const NotesHomePage({super.key});

  @override
  ConsumerState<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends ConsumerState<NotesHomePage> {
  String? _query;
  Timer? _debounce;
  StatusFilter _status = StatusFilter.all;
  DateTime? _day;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  FilterParams get _params =>
      FilterParams(query: _query, status: _status, day: _day);

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(_notesProvider(_params));

    return Scaffold(
      appBar: AppBar(
        title: const Text('FieldNotes XR'),
        actions: [
          IconButton(
            tooltip: 'Mapa',
            onPressed: () => context.push('/map'),
            icon: const Icon(Icons.map_outlined),
          ),
          IconButton(
            tooltip: 'Calendario',
            onPressed: () => context.push('/calendar'),
            icon: const Icon(Icons.event),
          ),
          IconButton(
            tooltip: 'Diagnóstico',
            onPressed: () => context.push('/diagnostics'),
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          // Búsqueda con debounce
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 250), () {
                  setState(() => _query = (v.trim().isEmpty) ? null : v.trim());
                });
              },

            ),
          ),

          // Filtro por estado (Todas / Pendientes / Completadas)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<StatusFilter>(
              segments: const [
                ButtonSegment(
                  value: StatusFilter.all,
                  label: Text('Todas'),
                  icon: Icon(Icons.inbox_outlined),
                ),
                ButtonSegment(
                  value: StatusFilter.pending,
                  label: Text('Pendientes'),
                  icon: Icon(Icons.radio_button_unchecked),
                ),
                ButtonSegment(
                  value: StatusFilter.completed,
                  label: Text('Completadas'),
                  icon: Icon(Icons.check_circle_outline),
                ),
              ],
              selected: <StatusFilter>{_status},
              onSelectionChanged: (sel) {
                setState(() => _status = sel.first);
              },
            ),
          ),

          // Filtro por día (dueDate)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _day ?? now,
                        firstDate: DateTime(now.year - 1),
                        lastDate: DateTime(now.year + 2),
                      );
                      if (picked != null) setState(() => _day = picked);
                    },
                    icon: const Icon(Icons.today_outlined),
                    label: Text(
                      _day == null
                          ? 'Filtrar por día'
                          : 'Día: ${_day!.toLocal().toString().split(' ').first}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_day != null)
                  IconButton(
                    tooltip: 'Quitar filtro de día',
                    onPressed: () => setState(() => _day = null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          Expanded(
            child: notesAsync.when(
              data: (notes) => notes.isEmpty
                  ? const Center(child: Text('No hay notas para estos filtros'))
                  : RefreshIndicator(
                      onRefresh: () async =>
                          ref.invalidate(_notesProvider(_params)),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: notes.length,
                        separatorBuilder: (_, __) => const Divider(height: 0),
                        itemBuilder: (context, i) {
                          final n = notes[i];
                          final prov = imageProviderFromDataUrl(n.imagePath);

                          return Dismissible(
                            key: ValueKey(n.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            confirmDismiss: (d) async {
                              return await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Eliminar nota'),
                                      content: const Text(
                                        '¿Deseas eliminar esta nota?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Cancelar'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Eliminar'),
                                        ),
                                      ],
                                    ),
                                  ) ??
                                  false;
                            },
                            onDismissed: (_) async {
                              await NotesRepository.instance.delete(n.id);
                              ref.invalidate(_notesProvider(_params));
                            },
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 250),
                              opacity: n.completed ? 0.55 : 1,
                              child: ListTile(

                                leading: (prov == null)
                                    ? const CircleAvatar(child: Icon(Icons.note_alt))
                                    : CircleAvatar(backgroundImage: prov),
                                title: Text(
                                  n.title,
                                  style: n.completed
                                      ? const TextStyle(
                                          decoration:
                                              TextDecoration.lineThrough,
                                        )
                                      : null,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (n.description?.isNotEmpty == true)
                                      Text(n.description!),
                                    Row(
                                      children: [
                                        if (n.lat != null && n.lon != null)
                                          Text(
                                            '(${n.lat!.toStringAsFixed(4)}, ${n.lon!.toStringAsFixed(4)})',
                                          ),
                                        if (n.dueDate != null) ...[
                                          const SizedBox(width: 8),
                                          Chip(
                                            label: Text(
                                              'Vence: ${n.dueDate!.toLocal().toString().split(' ').first}',
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                onTap: () async {
                                  final res = await context.push('/edit?id=${n.id}');
                                  if (res == true) {
                                    ref.refresh(_notesProvider(_params));
                                  }

                                },
                                trailing: Checkbox(
                                  value: n.completed,
                                  onChanged: (v) async {
                                    await NotesRepository.instance.toggleCompleted(n.id, v ?? false);
                                    ref.refresh(_notesProvider(_params)); // vuelve a cargar con los mismos filtros
                                  },
                                ),

                              ),
                            ),
                          );
                        },
                      ),
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await context.push('/edit');
          if (res == true) {
            ref.refresh(_notesProvider(_params)); // refresco directo
          }
        },

        label: const Text('Nueva Nota'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
