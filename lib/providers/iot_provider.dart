import 'package:flutter/foundation.dart';
import '../core/app_constants.dart';
import '../models/iot_models.dart';

class IotProvider extends ChangeNotifier {
  bool _isDemoMode = true;
  bool _isOnline = true;
  String _selectedKumbung = 'Kumbung 01';

  SensorData _sensor = SensorData(
    temperature: 27.5,
    humidity: 83.0,
    updatedAt: DateTime.now().millisecondsSinceEpoch,
  );

  ActuatorState _actuator = ActuatorState(
    mode: 'auto',
    mistMaker: true,
    exhaustFan: false,
  );

  ThresholdsModel _thresholds = ThresholdsModel(
    humidityMin: AppConstants.defaultHumidityMin,
    humidityMax: AppConstants.defaultHumidityMax,
    tempMax: AppConstants.defaultTempMax,
  );

  // Getters
  bool get isDemoMode => _isDemoMode;
  bool get isOnline => _isOnline;
  String get selectedKumbung => _selectedKumbung;
  SensorData get sensor => _sensor;
  ActuatorState get actuator => _actuator;
  ThresholdsModel get thresholds => _thresholds;

  void setKumbung(String name) {
    _selectedKumbung = name;
    notifyListeners();
  }

  void setDemoMode(bool value) {
    _isDemoMode = value;
    notifyListeners();
  }

  // Berguna untuk simulasi tampilan offline (layar 09) saat demo/testing
  void setOnlineStatus(bool online) {
    _isOnline = online;
    notifyListeners();
  }

  void setActuatorMode(String mode) {
    _actuator = ActuatorState(
      mode: mode,
      mistMaker: _actuator.mistMaker,
      exhaustFan: _actuator.exhaustFan,
    );
    notifyListeners();
  }

  void toggleMistMaker(bool value) {
    if (!_isOnline || _actuator.mode != 'manual') return;
    _actuator = ActuatorState(
      mode: _actuator.mode,
      mistMaker: value,
      exhaustFan: _actuator.exhaustFan,
    );
    notifyListeners();
  }

  void toggleExhaustFan(bool value) {
    if (!_isOnline || _actuator.mode != 'manual') return;
    _actuator = ActuatorState(
      mode: _actuator.mode,
      mistMaker: _actuator.mistMaker,
      exhaustFan: value,
    );
    notifyListeners();
  }

  void updateThresholds({
    double? humidityMin,
    double? humidityMax,
    double? tempMax,
  }) {
    _thresholds = ThresholdsModel(
      humidityMin: humidityMin ?? _thresholds.humidityMin,
      humidityMax: humidityMax ?? _thresholds.humidityMax,
      tempMax: tempMax ?? _thresholds.tempMax,
    );
    notifyListeners();
  }
}