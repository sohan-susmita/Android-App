import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

// NOTE: Keep API keys out of version control in real apps (use --dart-define or a secrets file).
const String openWeatherApiKey = 'e63147dd84d2123e83393619fd28bda0';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SkyCast',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF9CAF5A), // olive green
          secondary: Color(0xFF3FE0C5), // sea green
          surface: Color(0xFF1A2013),
          surfaceContainer: Color(0xFF12160D),
        ),
      ),
      home: const WeatherHomePage(),
    );
  }
}

enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  snow,
  thunderstorm,
}

WeatherCondition conditionFromCode(int code) {
  if (code == 800) return WeatherCondition.clear;
  if (code == 801 || code == 802) return WeatherCondition.partlyCloudy;
  if (code == 803 || code == 804) return WeatherCondition.cloudy;
  if (code >= 200 && code < 300) return WeatherCondition.thunderstorm;
  if (code >= 300 && code < 400) return WeatherCondition.drizzle;
  if (code >= 500 && code < 600) return WeatherCondition.rain;
  if (code >= 600 && code < 700) return WeatherCondition.snow;
  if (code >= 700 && code < 800) return WeatherCondition.fog;
  return WeatherCondition.cloudy;
}

String conditionLabel(WeatherCondition condition) {
  switch (condition) {
    case WeatherCondition.clear:
      return 'Clear sky';
    case WeatherCondition.partlyCloudy:
      return 'Partly cloudy';
    case WeatherCondition.cloudy:
      return 'Cloudy';
    case WeatherCondition.fog:
      return 'Foggy';
    case WeatherCondition.drizzle:
      return 'Light drizzle';
    case WeatherCondition.rain:
      return 'Rain';
    case WeatherCondition.snow:
      return 'Snow';
    case WeatherCondition.thunderstorm:
      return 'Thunderstorm';
  }
}

class WeatherPainter extends CustomPainter {
  WeatherPainter(this.condition);

  final WeatherCondition condition;

  static const Color sunColor = Color(0xFFE7C66B);
  static const Color cloudColor = Color(0xFFF2F4EC);
  static const Color accentColor = Color(0xFF6FD6C4);
  static const Color boltColor = Color(0xFFF4D35E);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    void drawSun(double cx, double cy, double r) {
      final paint = Paint()..color = sunColor;
      canvas.drawCircle(Offset(cx, cy), r, paint);
      final ray = Paint()
        ..color = sunColor
        ..strokeWidth = s * 0.035
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4;
        final x1 = cx + cos(a) * (r + s * 0.06);
        final y1 = cy + sin(a) * (r + s * 0.06);
        final x2 = cx + cos(a) * (r + s * 0.16);
        final y2 = cy + sin(a) * (r + s * 0.16);
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), ray);
      }
    }

    void drawCloud(double cx, double cy, double r, Color color) {
      final paint = Paint()..color = color;
      canvas.drawCircle(Offset(cx - r * 0.7, cy), r * 0.55, paint);
      canvas.drawCircle(Offset(cx + r * 0.7, cy), r * 0.5, paint);
      canvas.drawCircle(Offset(cx, cy - r * 0.35), r * 0.7, paint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - r * 1.15, cy - r * 0.05, r * 2.3, r * 0.95),
          Radius.circular(r * 0.47),
        ),
        paint,
      );
    }

    switch (condition) {
      case WeatherCondition.clear:
        drawSun(s * 0.5, s * 0.5, s * 0.2);
        break;
      case WeatherCondition.partlyCloudy:
        drawSun(s * 0.38, s * 0.36, s * 0.14);
        drawCloud(s * 0.56, s * 0.62, s * 0.22, cloudColor);
        break;
      case WeatherCondition.cloudy:
        drawCloud(s * 0.42, s * 0.46, s * 0.2, cloudColor.withValues(alpha: 0.7));
        drawCloud(s * 0.58, s * 0.58, s * 0.24, cloudColor);
        break;
      case WeatherCondition.fog:
        drawCloud(s * 0.5, s * 0.38, s * 0.2, cloudColor);
        final line = Paint()
          ..color = accentColor
          ..strokeWidth = s * 0.04
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final y = s * (0.62 + i * 0.1);
          canvas.drawLine(Offset(s * 0.26, y), Offset(s * 0.74, y), line);
        }
        break;
      case WeatherCondition.drizzle:
        drawCloud(s * 0.5, s * 0.4, s * 0.22, cloudColor);
        final drop = Paint()
          ..color = accentColor
          ..strokeWidth = s * 0.03
          ..strokeCap = StrokeCap.round;
        for (var i = -1; i <= 1; i++) {
          final x = s * 0.5 + i * s * 0.18;
          canvas.drawLine(Offset(x, s * 0.66), Offset(x, s * 0.74), drop);
        }
        break;
      case WeatherCondition.rain:
        drawCloud(s * 0.5, s * 0.4, s * 0.22, cloudColor);
        final drop = Paint()
          ..color = accentColor
          ..strokeWidth = s * 0.035
          ..strokeCap = StrokeCap.round;
        for (var i = -1; i <= 1; i++) {
          final x = s * 0.5 + i * s * 0.18;
          canvas.drawLine(Offset(x, s * 0.64), Offset(x, s * 0.8), drop);
        }
        break;
      case WeatherCondition.snow:
        drawCloud(s * 0.5, s * 0.4, s * 0.22, cloudColor);
        final flake = Paint()..color = accentColor;
        for (var i = -1; i <= 1; i++) {
          final x = s * 0.5 + i * s * 0.18;
          canvas.drawCircle(Offset(x, s * 0.72), s * 0.03, flake);
        }
        break;
      case WeatherCondition.thunderstorm:
        drawCloud(s * 0.5, s * 0.38, s * 0.22, cloudColor);
        final bolt = Paint()..color = boltColor;
        final path = Path();
        path.moveTo(s * 0.52, s * 0.56);
        path.lineTo(s * 0.4, s * 0.74);
        path.lineTo(s * 0.5, s * 0.74);
        path.lineTo(s * 0.44, s * 0.92);
        path.lineTo(s * 0.62, s * 0.68);
        path.lineTo(s * 0.5, s * 0.68);
        path.close();
        canvas.drawPath(path, bolt);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WeatherIcon extends StatelessWidget {
  const WeatherIcon({required this.condition, this.size = 48, super.key});

  final WeatherCondition condition;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: WeatherPainter(condition),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final TextEditingController _cityController = TextEditingController();
  WeatherData? _weatherData;
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _locateAndLoad();
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _locateAndLoad() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location off');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Permission denied');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
      ).timeout(const Duration(seconds: 15));
      final geoUri = Uri.parse(
        'https://api.openweathermap.org/geo/1.0/reverse?lat=${position.latitude}&lon=${position.longitude}&limit=1&appid=$openWeatherApiKey',
      );
      final geoResp = await http.get(geoUri).timeout(const Duration(seconds: 12));
      String name = 'Current location';
      String country = '';
      if (geoResp.statusCode == 200) {
        final geo = jsonDecode(geoResp.body) as List<dynamic>;
        if (geo.isNotEmpty) {
          final item = geo.first as Map<String, dynamic>;
          final area = item['state'] as String?;
          name = item['name'] as String? ?? area ?? 'Current location';
          country = item['country'] as String? ?? '';
        }
      }
      final weather = await _fetchForecast(
        position.latitude,
        position.longitude,
        name,
        country,
      );
      if (!mounted) return;
      setState(() {
        _weatherData = weather;
      });
    } catch (e) {
      // Fallback to a major Bangladesh city when location is unavailable.
      await _loadWeather('Dhaka');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadWeather(String city) async {
    final trimmedCity = city.trim();
    if (trimmedCity.isEmpty) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Please enter a city or area name.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final location = await _fetchLocation(trimmedCity);
      final weather = await _fetchForecast(
        location['latitude'] as double,
        location['longitude'] as double,
        location['name'] as String,
        location['country'] as String,
      );
      if (!mounted) return;
      setState(() {
        _weatherData = weather;
        _cityController.text = trimmedCity;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage =
          'Unable to load weather right now. Please try another place.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>> _fetchLocation(String city) async {
    final uri = Uri.parse(
      'https://api.openweathermap.org/geo/1.0/direct?q=${Uri.encodeComponent(city)}&limit=5&appid=$openWeatherApiKey',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Location lookup failed');
    final body = jsonDecode(response.body) as List<dynamic>;
    if (body.isEmpty) throw Exception('Place not found');

    // Prefer Bangladesh results when available.
    final bangladesh = body.where((e) => e['country'] == 'BD');
    final item = (bangladesh.isNotEmpty ? bangladesh.first : body.first)
        as Map<String, dynamic>;
    return {
      'name': item['name'],
      'country': item['country'],
      'latitude': item['lat'],
      'longitude': item['lon'],
    };
  }

  Future<WeatherData> _fetchForecast(
    double latitude,
    double longitude,
    String name,
    String country,
  ) async {
    try {
      return await _fetchOneCall(latitude, longitude, name, country);
    } catch (e) {
      return await _fetchLegacy(latitude, longitude, name, country);
    }
  }

  Future<WeatherData> _fetchOneCall(
    double latitude,
    double longitude,
    String name,
    String country,
  ) async {
    final uri = Uri.parse(
      'https://api.openweathermap.org/data/3.0/onecall?lat=$latitude&lon=$longitude&units=metric&exclude=minutely,hourly,alerts&appid=$openWeatherApiKey',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Forecast lookup failed');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final tzOffset = (body['timezone_offset'] as num?)?.toInt() ?? 0;

    final current = body['current'] as Map<String, dynamic>;
    final currentCondition =
        conditionFromCode((current['weather'][0]['id'] as num).toInt());
    final daily = (body['daily'] as List<dynamic>).cast<Map<String, dynamic>>();

    final forecast = daily.map((d) {
      final dt = (d['dt'] as num).toInt();
      final date = DateTime.fromMillisecondsSinceEpoch(
        (dt + tzOffset) * 1000,
        isUtc: true,
      );
      final isToday = daily.indexOf(d) == 0;
      final w = d['weather'][0] as Map<String, dynamic>;
      return ForecastItem(
        dayLabel: isToday ? 'Today' : DateFormat('EEE').format(date),
        condition: conditionFromCode((w['id'] as num).toInt()),
        maxTemp: (d['temp']['max'] as num).toDouble(),
        minTemp: (d['temp']['min'] as num).toDouble(),
        pop: ((d['pop'] as num?)?.toDouble() ?? 0),
      );
    }).toList();

    return WeatherData(
      cityName: name,
      country: country,
      temperature: (current['temp'] as num).toDouble(),
      feelsLike: (current['feels_like'] as num).toDouble(),
      humidity: (current['humidity'] as num).toInt(),
      windSpeedKmh: (current['wind_speed'] as num).toDouble() * 3.6,
      condition: currentCondition,
      forecast: forecast,
    );
  }

  Future<WeatherData> _fetchLegacy(
    double latitude,
    double longitude,
    String name,
    String country,
  ) async {
    final currentUri = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather?lat=$latitude&lon=$longitude&units=metric&appid=$openWeatherApiKey',
    );
    final currentResp =
        await http.get(currentUri).timeout(const Duration(seconds: 12));
    if (currentResp.statusCode != 200) {
      throw Exception('Forecast lookup failed');
    }
    final current = jsonDecode(currentResp.body) as Map<String, dynamic>;
    final currentCondition =
        conditionFromCode((current['weather'][0]['id'] as num).toInt());

    final forecastUri = Uri.parse(
      'https://api.openweathermap.org/data/2.5/forecast?lat=$latitude&lon=$longitude&units=metric&appid=$openWeatherApiKey',
    );
    final forecastResp =
        await http.get(forecastUri).timeout(const Duration(seconds: 12));
    final forecastBody = jsonDecode(forecastResp.body) as Map<String, dynamic>;
    final list = (forecastBody['list'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    final byDay = <String, Map<String, dynamic>>{};
    for (final item in list) {
      final dt = (item['dt'] as num).toInt();
      final date = DateTime.fromMillisecondsSinceEpoch(dt * 1000);
      final key = DateFormat('yyyy-MM-dd').format(date);
      final t = (item['main']['temp'] as num).toDouble();
      final entry = byDay.putIfAbsent(key, () => {
            'max': t,
            'min': t,
            'dt': dt,
            'weather': item['weather'][0],
          });
      entry['max'] = max(entry['max'] as double, t);
      entry['min'] = min(entry['min'] as double, t);
    }

    final forecast = byDay.values.map((d) {
      final date = DateTime.fromMillisecondsSinceEpoch((d['dt'] as int) * 1000);
      final w = d['weather'] as Map<String, dynamic>;
      return ForecastItem(
        dayLabel: DateFormat('EEE').format(date),
        condition: conditionFromCode((w['id'] as num).toInt()),
        maxTemp: d['max'] as double,
        minTemp: d['min'] as double,
        pop: 0,
      );
    }).toList();

    return WeatherData(
      cityName: current['name'] as String? ?? name,
      country: country,
      temperature: (current['main']['temp'] as num).toDouble(),
      feelsLike: (current['main']['feels_like'] as num).toDouble(),
      humidity: (current['main']['humidity'] as num).toInt(),
      windSpeedKmh: (current['wind']['speed'] as num).toDouble() * 3.6,
      condition: currentCondition,
      forecast: forecast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF10140B), Color(0xFF283A1C), Color(0xFF3E5326)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const WeatherIcon(
                          condition: WeatherCondition.partlyCloudy,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SkyCast',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              'Accurate weather across Bangladesh.',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoading ? null : _locateAndLoad,
                        icon: const Icon(Icons.my_location_rounded,
                            color: Colors.white),
                        tooltip: 'Use my current location',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      border:
                          Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.search_rounded,
                                color: Colors.white70),
                            const SizedBox(width: 8),
                            Text(
                              'Find a city or area',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cityController,
                                textInputAction: TextInputAction.search,
                                onSubmitted: _loadWeather,
                                autocorrect: false,
                                enableSuggestions: false,
                                smartDashesType: SmartDashesType.disabled,
                                smartQuotesType: SmartQuotesType.disabled,
                                spellCheckConfiguration:
                                    const SpellCheckConfiguration.disabled(),
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor:
                                      Colors.black.withValues(alpha: 0.18),
                                  hintText: 'Search city, district or village',
                                  hintStyle:
                                      const TextStyle(color: Colors.white54),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => _loadWeather(_cityController.text),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF9CAF5A),
                                foregroundColor:
                                    const Color(0xFF10140B),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                              ),
                              child: const Icon(Icons.search_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: CircularProgressIndicator(
                          color: Color(0xFF9CAF5A),
                        ),
                      ),
                    )
                  else if (_errorMessage.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16)),
                      ),
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.white),
                      ),
                    )
                  else if (_weatherData != null)
                    _buildResult(theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(ThemeData theme) {
    final w = _weatherData!;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.cityName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          w.country,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: WeatherIcon(condition: w.condition, size: 44),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '${w.temperature.toStringAsFixed(0)}°C',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 46,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                conditionLabel(w.condition),
                style:
                    const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _infoChip(Icons.thermostat_outlined,
                      'Feels ${w.feelsLike.toStringAsFixed(0)}°C'),
                  _infoChip(Icons.water_drop_outlined,
                      '${w.humidity}% Humidity'),
                  _infoChip(Icons.air_outlined,
                      '${w.windSpeedKmh.toStringAsFixed(0)} km/h'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Next ${w.forecast.length} days',
          style: theme.textTheme.titleMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: w.forecast.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = w.forecast[index];
              return Container(
                width: 110,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.dayLabel,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    WeatherIcon(condition: item.condition, size: 30),
                    const SizedBox(height: 6),
                    Text(
                      '${item.maxTemp.toStringAsFixed(0)}° / ${item.minTemp.toStringAsFixed(0)}°',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    if (item.pop > 0.05)
                      Text(
                        '${(item.pop * 100).toInt()}% rain',
                        style: const TextStyle(
                            color: Color(0xFF6FD6C4), fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}

class WeatherData {
  const WeatherData({
    required this.cityName,
    required this.country,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeedKmh,
    required this.condition,
    required this.forecast,
  });

  final String cityName;
  final String country;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeedKmh;
  final WeatherCondition condition;
  final List<ForecastItem> forecast;
}

class ForecastItem {
  const ForecastItem({
    required this.dayLabel,
    required this.condition,
    required this.maxTemp,
    required this.minTemp,
    required this.pop,
  });

  final String dayLabel;
  final WeatherCondition condition;
  final double maxTemp;
  final double minTemp;
  final double pop;
}
