import 'package:lumenpass_core/lumenpass_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences-backed key-value store for non-sensitive app settings.
class LocalStorageService implements KeyValueStore {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  @override
  Future<String?> read(String key) async {
    final prefs = await _instance;
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String? value) async {
    final prefs = await _instance;
    final saved = value == null
        ? await prefs.remove(key)
        : await prefs.setString(key, value);
    if (!saved) throw StateError('Could not save local settings.');
  }

  @override
  Future<void> delete(String key) => write(key, null);
}
