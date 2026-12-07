import 'package:flutter_test/flutter_test.dart';

import 'package:smart_garden_ai/features/weather/data/models/current_weather_model.dart';

Map<String, Object?> _owmJson(String icon) => {
      'name': 'Kandy',
      'dt': 1700000000,
      'main': {'temp': 20.0, 'humidity': 80},
      'weather': [
        {'main': 'Clear', 'description': 'clear sky', 'icon': icon},
      ],
    };

void main() {
  test('reads night from the OpenWeatherMap icon code', () {
    expect(CurrentWeatherModel.fromOpenWeatherJson(_owmJson('01n')).isNight, isTrue);
    expect(CurrentWeatherModel.fromOpenWeatherJson(_owmJson('01d')).isNight, isFalse);
  });

  test('isNight survives the cache round trip, and old caches default to day', () {
    final night = CurrentWeatherModel.fromOpenWeatherJson(_owmJson('01n'));
    expect(CurrentWeatherModel.fromCacheJson(night.toCacheJson()).isNight, isTrue);

    final oldCache = night.toCacheJson()..remove('isNight');
    expect(CurrentWeatherModel.fromCacheJson(oldCache).isNight, isFalse);
  });
}
