import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../notes/data/notes_repository.dart';
import '../notes/domain/note.dart';

final _notesProvider = FutureProvider.autoDispose<List<Note>>(
  (ref) => NotesRepository.instance.getAll(limit: 1000),
);

class NotesMapPage extends ConsumerWidget {
  const NotesMapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(_notesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de Notas'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(_notesProvider),
          ),
        ],
      ),

      body: notesAsync.when(
        data: (notes) {
          final markers = notes
              .where((n) => n.lat != null && n.lon != null)
              .map(
                (n) => Marker(
                  width: 44,
                  height: 44,
                  point: LatLng(n.lat!, n.lon!),
                  child: const Icon(Icons.location_on, size: 36),
                ),
              )
              .toList();

          final center = markers.isNotEmpty
              ? markers.first.point
              : const LatLng(-0.1807, -78.4678); // Quito por defecto

          return FlutterMap(
            options: MapOptions(initialCenter: center, initialZoom: 12),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.fieldnotes_xr',
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
