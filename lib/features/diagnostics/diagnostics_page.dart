import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notes/data/notes_repository.dart';


class DiagnosticsPage extends ConsumerStatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  ConsumerState<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends ConsumerState<DiagnosticsPage> {
  bool _busy = false;
  String _info = '';

  Future<void> _genData() async {
    setState(() {
      _busy = true;
      _info = 'Generando 1000 notas...';
    });
    final t0 = DateTime.now();
    await NotesRepository.instance.generateFake(1000);
    final dt = DateTime.now().difference(t0).inMilliseconds;
    setState(() {
      _busy = false;
      _info = 'Insertadas 1000 notas en ${dt}ms';
    });
  }

  Future<void> _clearData() async {
    // Sembast no tiene truncate directo por store en esta demo rápida;
    // eliminamos obteniendo todo y borrando.
    setState(() => _busy = true);
    final notes = await NotesRepository.instance.getAll(limit: 50000);
    for (final n in notes) {
      await NotesRepository.instance.delete(n.id);
    }
    setState(() {
      _busy = false;
      _info = 'Base limpia.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pruebas de rendimiento y almacenamiento',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _genData,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Stress test: +1000 notas'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _clearData,
                icon: const Icon(Icons.delete_sweep),
                label: const Text('Limpiar datos'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (_info.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_info),
          ),
          const SizedBox(height: 24),
          const Text(
            'Qué observar (Android vs Web):\n'
                '• Tiempo de inserción masiva.\n'
                '• Fluidez al volver a la lista (scroll con miles de ítems).\n'
                '• Uso de memoria (Android Profiler vs Task Manager del navegador).\n'
                '• Tamaño del artefacto: APK vs build/web (compara pesajes).\n'
                '• Latencia de permisos (ubicación/fotos).',
          ),
        ],
      ),
    );
  }
}
