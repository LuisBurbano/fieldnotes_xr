import 'package:flutter/material.dart';
import '../domain/weather_models.dart';

class WeatherCard extends StatelessWidget {
  final WeatherNow data;
  const WeatherCard({super.key, required this.data});

  IconData _iconFor(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if ([1,2,3].contains(code)) return Icons.cloud_queue;
    if ([45,48].contains(code)) return Icons.deblur;      // niebla
    if ([51,53,55,56,57].contains(code)) return Icons.grain; // llovizna
    if ([61,63,65,66,67].contains(code)) return Icons.umbrella_outlined;
    if ([71,73,75,77].contains(code)) return Icons.ac_unit_outlined;
    if ([80,81,82].contains(code)) return Icons.grain;
    if ([95,96,99].contains(code)) return Icons.flash_on_outlined;
    return Icons.device_thermostat;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(_iconFor(data.weatherCode), size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.bodyLarge!,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${data.temperatureC.toStringAsFixed(1)} °C • ${data.description}'),
                    const SizedBox(height: 4),
                    Text('Humedad: ${data.humidity}%'),
                    Text('Viento: ${data.windKmh.toStringAsFixed(0)} km/h'),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
