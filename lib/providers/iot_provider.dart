import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/app_constants.dart';
import '../models/iot_models.dart';
import '../services/firebase_iot_service.dart';

class IotProvider extends ChangeNotifier {
  final _firebaseService = FirebaseIotService();
  StreamSubscription<SensorData>? _sensorSub;
  StreamSubscription<ActuatorState>? _actuatorSub;
  StreamSubscription<ThresholdsModel>? _thresholdSub;
  StreamSubscription<List<SensorData>>? _historySub;

  bool _isDemoMode = true;
  bool _isOnline = true;
  String _selectedKumbung = 'Kumbung 01';
  List<SensorData> _history = [];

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

  bool get isDemoMode => _isDemoMode;
  bool get isOnline => _isOnline;
  String get selectedKumbung => _selectedKumbung;
  SensorData get sensor => _sensor;
  ActuatorState get actuator => _actuator;
  ThresholdsModel get thresholds => _thresholds;
  List<SensorData> get history => List.unmodifiable(_history);

  void setKumbung(String name) {
    _selectedKumbung = name;
    notifyListeners();
  }

  void setDemoMode(bool value) {
    _isDemoMode = value;
    if (value) {
      _cancelStreams();
      _history = [];
      _isOnline = true;
    } else {
      _startFirebaseStreams();
    }
    notifyListeners();
  }

  void _startFirebaseStreams() {
    _cancelStreams();
    _sensorSub = _firebaseService.streamCurrentSensor().listen(
      (data) {
        _sensor = data;
        _isOnline = true;
        notifyListeners();
      },
      onError: (_) {
        _isOnline = false;
        notifyListeners();
      },
    );

    _actuatorSub = _firebaseService.streamActuator().listen(
      (state) {
        _actuator = state;
        notifyListeners();
      },
      onError: (_) {},
    );

    _thresholdSub = _firebaseService.streamThresholds().listen(
      (t) {
        _thresholds = t;
        notifyListeners();
      },
      onError: (_) {},
    );

    _historySub = _firebaseService.streamSensorHistory().listen(
      (items) {
        _history = items;
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  void _cancelStreams() {
    _sensorSub?.cancel();
    _actuatorSub?.cancel();
    _thresholdSub?.cancel();
    _historySub?.cancel();
    _sensorSub = null;
    _actuatorSub = null;
    _thresholdSub = null;
    _historySub = null;
  }

  void setOnlineStatus(bool online) {
    _isOnline = online;
    notifyListeners();
  }

  Future<void> setActuatorMode(String mode) async {
    _actuator = ActuatorState(
      mode: mode,
      mistMaker: _actuator.mistMaker,
      exhaustFan: _actuator.exhaustFan,
    );
    notifyListeners();
    if (!_isDemoMode) {
      await _firebaseService.updateActuator(mode: mode);
    }
  }

  Future<void> toggleMistMaker(bool value) async {
    if (!_isOnline || _actuator.mode != 'manual') return;
    _actuator = ActuatorState(
      mode: _actuator.mode,
      mistMaker: value,
      exhaustFan: _actuator.exhaustFan,
    );
    notifyListeners();
    if (!_isDemoMode) {
      await _firebaseService.updateActuator(mistMaker: value);
    }
  }

  Future<void> toggleExhaustFan(bool value) async {
    if (!_isOnline || _actuator.mode != 'manual') return;
    _actuator = ActuatorState(
      mode: _actuator.mode,
      mistMaker: _actuator.mistMaker,
      exhaustFan: value,
    );
    notifyListeners();
    if (!_isDemoMode) {
      await _firebaseService.updateActuator(exhaustFan: value);
    }
  }

  Future<void> updateThresholds({
    double? humidityMin,
    double? humidityMax,
    double? tempMax,
  }) async {
    _thresholds = ThresholdsModel(
      humidityMin: humidityMin ?? _thresholds.humidityMin,
      humidityMax: humidityMax ?? _thresholds.humidityMax,
      tempMax: tempMax ?? _thresholds.tempMax,
    );
    notifyListeners();
    if (!_isDemoMode) {
      await _firebaseService.updateThresholds(_thresholds);
    }
  }

  @override
  void dispose() {
    _cancelStreams();
    super.dispose();
  }
}