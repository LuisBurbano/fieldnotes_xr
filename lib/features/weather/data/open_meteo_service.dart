import 'package:dio/dio.dart';
import '../domain/weather_models.dart';

class OpenMeteoService {
  OpenMeteoService._();
  static final OpenMeteoService instance = OpenMeteoService._();
  final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));

  Future<WeatherNow> getCurrentWeather({required double lat, required double lon}) async {
    final url = 'https://api.open-meteo.com/v1/forecast';
    final params = {
      'latitude': lat,
      'longitude': lon,
      'current': 'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
    };
    final res = await _dio.get(url, queryParameters: params);
    final cur = res.data['current'];
    return WeatherNow(
      temperatureC: (cur['temperature_2m'] as num).toDouble(),
      humidity: (cur['relative_humidity_2m'] as num).toInt(),
      windKmh: ((cur['wind_speed_10m'] as num).toDouble()),
      weatherCode: (cur['weather_code'] as num).toInt(),
    );
  }

  Future<List<GeoPlace>> searchPlaces(String name, {int count = 5, String lang = 'es'}) async {
    final url = 'https://geocoding-api.open-meteo.com/v1/search';
    final res = await _dio.get(url, queryParameters: {
      'name': name,
      'count': count,
      'language': lang,
      'format': 'json',
    });
    final list = (res.data['results'] as List?) ?? [];
    return list.map((m) => GeoPlace(
      name: m['name'] ?? '',
      country: m['country'] ?? '',
      lat: (m['latitude'] as num).toDouble(),
      lon: (m['longitude'] as num).toDouble(),
    )).toList();
  }
}
