import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/notes/presentation/calendar_page.dart';
import '../features/notes/presentation/notes_home_page.dart';
import '../features/notes/presentation/note_edit_page.dart';
import '../features/map/notes_map_page.dart';
import '../features/diagnostics/diagnostics_page.dart';

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const NotesHomePage(),
        routes: [
          GoRoute(
            path: 'edit',
            name: 'edit',
            builder: (context, state) {
              final id = state.uri.queryParameters['id']; // null => nueva
              return NoteEditPage(noteId: id);
            },
          ),
          GoRoute(
            path: 'map',
            name: 'map',
            builder: (context, state) => const NotesMapPage(),
          ),
          GoRoute(
            path: 'diagnostics',
            name: 'diagnostics',
            builder: (context, state) => const DiagnosticsPage(),
          ),
          GoRoute(
            path: 'calendar',
            name: 'calendar',
            builder: (context, state) => const NotesCalendarPage(),
          ),

        ],
      ),
    ],
  );
}
