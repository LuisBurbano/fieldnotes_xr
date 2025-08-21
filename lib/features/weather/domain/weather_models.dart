class WeatherNow {
  final double temperatureC;
  final int humidity;
  final double windKmh;
  final int weatherCode;

  WeatherNow({
    required this.temperatureC,
    required this.humidity,
    required this.windKmh,
    required this.weatherCode,
  });

  String get description => wmoDesc(weatherCode);
  static String wmoDesc(int code) {
    if (code == 0) return 'Despejado';
    if ([1,2,3].contains(code)) return 'Parcialmente nublado';
    if ([45,48].contains(code)) return 'Niebla';
    if ([51,53,55,56,57].contains(code)) return 'Llovizna';
    if ([61,63,65,66,67].contains(code)) return 'Lluvia';
    if ([71,73,75,77].contains(code)) return 'Nieve';
    if ([80,81,82].contains(code)) return 'Chubascos';
    if ([95,96,99].contains(code)) return 'Tormenta';
    return 'Sin datos';
  }
}

class GeoPlace {
  final String name;
  final String country;
  final double lat;
  final double lon;
  GeoPlace({required this.name, required this.country, required this.lat, required this.lon});
}
