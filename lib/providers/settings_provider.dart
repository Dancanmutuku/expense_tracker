import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsProvider extends ChangeNotifier {
  bool isDarkMode = false;
  bool isLocked = false;
  String? _pin;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode = prefs.getBool('dark_mode') ?? false;
    _pin = prefs.getString('app_pin');
    isLocked = _pin != null;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    _pin = pin.trim().isEmpty ? null : pin.trim();
    isLocked = false;
    final prefs = await SharedPreferences.getInstance();
    if (_pin == null) {
      await prefs.remove('app_pin');
    } else {
      await prefs.setString('app_pin', _pin!);
    }
    notifyListeners();
  }

  bool unlock(String pin) {
    if (_pin == pin) {
      isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockNow() {
    if (_pin != null) {
      isLocked = true;
      notifyListeners();
    }
  }
}
