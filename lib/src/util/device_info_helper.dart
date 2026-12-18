import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

enum DeviceType { phone, tablet, unknown }

class DeviceInfoHelper {
  static final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();

  static String? _userAgent;

  /// User-Agent for event uploads, read once per process, e.g.
  /// `com.example.app/3.4.1 (Android 16; CPH2585)`.
  static Future<String> getUserAgent() async {
    final cached = _userAgent;
    if (cached != null) return cached;
    final info = await getDeviceInfo();
    final value = '${info['packageName']}/${info['appVersion']} '
        '(${info['osName']} ${info['osVersion']}; ${info['deviceModel']})';
    // Dart rejects non-ASCII header values, which would fail every upload.
    return _userAgent = value.replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  }

  static Future<Map<String, dynamic>> getDeviceInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final Map<String, dynamic> info = {
      'osName': Platform.isAndroid ? 'Android' : 'iOS',
      'osVersion': '',
      'deviceManufacturer': '',
      'deviceModel': '',
      'deviceName': '',
      'deviceType': DeviceType.unknown.name,
      'packageName': packageInfo.packageName,
      'appVersion': packageInfo.version,
    };

    if (Platform.isAndroid) {
      final androidInfo = await _deviceInfoPlugin.androidInfo;
      info['deviceManufacturer'] = androidInfo.manufacturer;
      info['deviceModel'] = androidInfo.model;
      info['deviceName'] = androidInfo.name;
      info['osVersion'] = androidInfo.version.release;
      info['deviceType'] = "Android";
    } else if (Platform.isIOS) {
      final iosInfo = await _deviceInfoPlugin.iosInfo;
      info['deviceManufacturer'] = 'Apple';
      info['deviceModel'] = iosInfo.modelName;
      info['deviceName'] = iosInfo.name;
      info['osVersion'] = iosInfo.systemVersion;
      info['deviceType'] = "iOS";
    }

    return info;
  }
}
