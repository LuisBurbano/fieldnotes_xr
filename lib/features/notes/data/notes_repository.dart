import 'dart:math';
import 'package:sembast/sembast.dart';

import '../../../shared/services/sembast_database.dart';
import '../domain/note.dart';

class NotesRepository {
  NotesRepository._();
  static final NotesRepository instance = NotesRepository._();

  final _store = stringMapStoreFactory.store('notes');

  Future<List<Note>> getAll({
    int limit = 200,
    String? query,
    bool?
    completed, // null => cualquiera, true => solo completas, false => solo pendientes
    DateTime? day, // null => cualquiera, si viene => solo dueDate ese día
  }) async {
    final db = await AppDatabase.instance.database();

    bool matches(Map<String, dynamic> m) {
      // Texto
      if (query != null && query.trim().isNotEmpty) {
        final q = query.toLowerCase();
        final title = (m['title'] ?? '').toString().toLowerCase();
        final desc = (m['description'] ?? '').toString().toLowerCase();
        if (!title.contains(q) && !desc.contains(q)) return false;
      }
      // Completadas / Pendientes
      if (completed != null) {
        final c = (m['completed'] as bool?) ?? false;
        if (c != completed) return false;
      }
      // Día (dueDate)
      if (day != null) {
        final dStr = m['dueDate'] as String?;
        if (dStr == null) return false;
        final d = DateTime.tryParse(dStr);
        if (d == null) return false;
        final sameDay =
            d.year == day.year && d.month == day.month && d.day == day.day;
        if (!sameDay) return false;
      }
      return true;
    }

    final finder = Finder(
      sortOrders: [SortOrder('createdAt', false)],
      filter: Filter.custom(
        (record) => matches(record.value as Map<String, dynamic>),
      ),
      limit: limit,
    );

    final records = await _store.find(db, finder: finder);
    return records.map((snap) => Note.fromMap(snap.value)).toList();
  }

  Future<Note?> getById(String id) async {
    final db = await AppDatabase.instance.database();
    final rec = await _store.record(id).get(db) as Map<String, dynamic>?;
    return rec == null ? null : Note.fromMap(rec);
  }

  Future<void> upsert(Note note) async {
    final db = await AppDatabase.instance.database();
    await _store.record(note.id).put(db, note.toMap());
  }

  Future<void> delete(String id) async {
    final db = await AppDatabase.instance.database();
    await _store.record(id).delete(db);
  }

  /// Genera N notas para pruebas de rendimiento
  Future<void> generateFake(int n) async {
    final rnd = Random();
    for (int i = 0; i < n; i++) {
      final id = 'gen_${DateTime.now().millisecondsSinceEpoch}_$i';
      final note = Note(
        id: id,
        title: 'Nota $i',
        description: 'Generada para stress test',
        createdAt: DateTime.now(),
        lat: -0.2 + rnd.nextDouble() * 0.4, // cerca del ecuador (😉)
        lon: -78.6 + rnd.nextDouble() * 0.4, // cerca de Quito
      );
      await upsert(note);
    }
  }

  Future<void> toggleCompleted(String id, bool value) async {
    final db = await AppDatabase.instance.database();
    final rec = await _store.record(id).get(db) as Map<String, dynamic>?;
    if (rec == null) return;
    final data = Map<String, dynamic>.from(rec); // <- clona (mutable)
    data['completed'] = value;
    await _store.record(id).put(db, data);
  }
}
