import 'package:fastpix_flutter_core_data/src/event/error_event.dart';
import 'package:fastpix_flutter_core_data/src/event/view_begin_event.dart';
import 'package:fastpix_flutter_core_data/src/util/device_info_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'Example',
      packageName: 'com.example.app',
      version: '3.4.1-é',
      buildNumber: '7',
      buildSignature: '',
    );
  });

  test('viewBegin and error carry the host app name and version', () async {
    final viewBegin = (await ViewBeginEvent.createViewBeginEvent()).toJson();
    final error = (await ErrorEvent.createErrorEvent()).toJson();
    for (final event in [viewBegin, error]) {
      expect(event['br'], 'com.example.app');
      expect(event['brvn'], '3.4.1-é');
    }
  });

  test('User-Agent names the app and is ASCII only', () async {
    final userAgent = await DeviceInfoHelper.getUserAgent();
    expect(userAgent, startsWith('com.example.app/3.4.1- ('));
    expect(userAgent, matches(RegExp(r'^[\x20-\x7E]+$')));
  });
}
