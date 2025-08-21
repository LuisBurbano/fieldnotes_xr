import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../../../shared/services/image_provider_x.dart';

import 'package:image/image.dart' as img;

// 👇 Imports RELATIVOS (ajustan bien sin depender del nombre del paquete)
import '../../../shared/widgets/loading_overlay.dart';
import '../../weather/data/open_meteo_service.dart';
import '../../weather/presentation/weather_card.dart';
import '../../weather/domain/weather_models.dart';

import '../data/notes_repository.dart';
import '../domain/note.dart';

class NoteEditPage extends ConsumerStatefulWidget {
  final String? noteId;

  const NoteEditPage({super.key, this.noteId});

  @override
  ConsumerState<NoteEditPage> createState() => _NoteEditPageState();
}

class _NoteEditPageState extends ConsumerState<NoteEditPage> {
  final _titleCtl = TextEditingController();
  final _descCtl = TextEditingController();
  DateTime? _dueDate;
  String? _imageDataUrl;
  double? _lat;
  double? _lon;
  bool _loading = false;
  Note? _existing;

  // ✅ Campos que te faltaban
  String? _placeName;        // Nombre “bonito” del lugar (geocoding)
  WeatherNow? _lastWeather;  // Última consulta de clima (opcional)

  @override
  void initState() {
    super.initState();
    _loadIfAny();
  }

  Future<void> _loadIfAny() async {
    if (widget.noteId == null) return;

    final fetched = await NotesRepository.instance.getById(widget.noteId!);
    if (!mounted) return;

    setState(() {
      _existing = fetched;
      if (fetched != null) {
        _titleCtl.text = fetched.title;
        _descCtl.text = fetched.description ?? '';
        _imageDataUrl = fetched.imagePath;
        _lat = fetched.lat;
        _lon = fetched.lon;
        _dueDate = fetched.dueDate; // 👈 aquí, después de obtener la nota
      }
    });
  }


  // ------- Imagen: galería y cámara con overlay + compresión ----------
  Future<void> _pickFromGallery() async {
    await LoadingOverlay.during(context, () async {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await _compressAndSet(bytes);
    }, message: 'Procesando imagen...');
  }

  Future<void> _takePhoto() async {
    if (kIsWeb) {
      // En Web normalmente abre file picker; avisamos y usamos galería
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En Web se abrirá el selector de archivos')),
      );
      return _pickFromGallery();
    }
    await LoadingOverlay.during(context, () async {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.camera, maxWidth: 1600);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await _compressAndSet(bytes);
    }, message: 'Abriendo cámara...');
  }

  Future<void> _compressAndSet(Uint8List bytes) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      final b64 = base64Encode(bytes);
      setState(() => _imageDataUrl = 'data:image/jpeg;base64,$b64');
      return;
    }
    final resized = img.copyResize(decoded, width: 800);
    final jpg = img.encodeJpg(resized, quality: 75);
    final b64 = base64Encode(jpg);
    setState(() => _imageDataUrl = 'data:image/jpeg;base64,$b64');
  }

  // ------------------------ Ubicación -------------------------------
  Future<void> _getLocation() async {
    setState(() => _loading = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permiso de ubicación denegado')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lon = pos.longitude;
        _placeName = null; // se resetea si viene de GPS
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ------------------- Geocodificación (Open-Meteo) -----------------
  Future<void> _searchCity() async {
    final controller = TextEditingController();
    final selected = await showDialog<GeoPlace>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buscar ciudad'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Ej. Quito, Guayaquil...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              final q = controller.text.trim();
              if (q.isEmpty) return;
              final results = await OpenMeteoService.instance.searchPlaces(q, count: 5, lang: 'es');
              if (!ctx.mounted) return;
              final chosen = await showDialog<GeoPlace>(
                context: ctx,
                builder: (ctx2) => SimpleDialog(
                  title: Text('Resultados para "$q"'),
                  children: results.isEmpty
                      ? [const Padding(padding: EdgeInsets.all(16), child: Text('Sin resultados'))]
                      : results.map((p) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx2, p),
                    child: Text('${p.name} (${p.country})'),
                  )).toList(),
                ),
              );
              Navigator.pop(ctx, chosen);
            },
            child: const Text('Buscar'),
          ),
        ],
      ),
    );

    if (selected != null) {
      setState(() {
        _lat = selected.lat;
        _lon = selected.lon;
        _placeName = '${selected.name}, ${selected.country}';
      });
    }
  }

  // --------------------------- Clima -------------------------------
  Future<void> _showWeather() async {
    if (_lat == null || _lon == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Primero establece la ubicación')),
      );
      return;
    }
    final data = await LoadingOverlay.during(
      context,
          () => OpenMeteoService.instance.getCurrentWeather(lat: _lat!, lon: _lon!),
      message: 'Consultando clima...',
    );
    if (!mounted) return;
    setState(() => _lastWeather = data);

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(_placeName ?? 'Ubicación actual',
                style: Theme.of(context).textTheme.titleMedium),
            WeatherCard(data: data),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // --------------------------- Guardar -----------------------------
  Future<void> _save() async {
    if (_titleCtl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El título es obligatorio')),
      );
      return;
    }
    final id = _existing?.id ?? const Uuid().v4();
    final now = _existing?.createdAt ?? DateTime.now();
    final note = Note(
      id: id,
      title: _titleCtl.text.trim(),
      description: _descCtl.text.trim().isEmpty ? null : _descCtl.text.trim(),
      createdAt: now,
      lat: _lat,
      lon: _lon,
      imagePath: _imageDataUrl,
      completed: _existing?.completed ?? false,
      dueDate: _dueDate,                    // 👈
    );

    await NotesRepository.instance.upsert(note);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nota guardada')),
      );
      Navigator.of(context).pop(true); // <- importante para refrescar la lista
    }
  }

  ImageProvider? _previewProvider() {
    return imageProviderFromDataUrl(_imageDataUrl);
  }


  @override
  Widget build(BuildContext context) {
    final imgProv = _previewProvider();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.noteId == null ? 'Nueva Nota' : 'Editar Nota'),
        actions: [
          IconButton(icon: const Icon(Icons.save_alt), onPressed: _save),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleCtl,
            decoration: const InputDecoration(
              labelText: 'Título',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Descripción',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          // ---- Acciones: adjuntar / cámara / ubicación
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Adjuntar'),
                ),
              ),
              const SizedBox(width: 8),
              if (!kIsWeb)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _takePhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Tomar foto'),
                  ),
                )
              else
                const Expanded(child: SizedBox()),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _getLocation,
                  icon: const Icon(Icons.my_location_outlined),
                  label: Text(_loading ? 'Obteniendo...' : 'Ubicación'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ---- Geocoding y Clima
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _searchCity,
                  icon: const Icon(Icons.search),
                  label: const Text('Buscar ciudad'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _showWeather,
                  icon: const Icon(Icons.cloud_outlined),
                  label: const Text('Ver clima'),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate ?? now,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 2),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                  icon: const Icon(Icons.event_outlined),
                  label: Text(_dueDate == null
                      ? 'Asignar fecha'
                      : 'Fecha: ${_dueDate!.toLocal().toString().split(' ').first}'),
                ),
              ),
              const SizedBox(width: 8),
              if (_dueDate != null)
                IconButton(
                  tooltip: 'Quitar fecha',
                  onPressed: () => setState(() => _dueDate = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),

          const SizedBox(height: 12),

          if (imgProv != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image(image: imgProv, height: 220, fit: BoxFit.cover),
            ),
          const SizedBox(height: 12),

          if (_lat != null && _lon != null)
            Text('Ubicación: (${_lat!.toStringAsFixed(5)}, ${_lon!.toStringAsFixed(5)})'),
          if (_placeName != null) Text('Lugar: $_placeName'),
          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
