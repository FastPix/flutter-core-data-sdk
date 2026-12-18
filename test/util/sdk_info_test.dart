import 'dart:io';

import 'package:fastpix_flutter_core_data/src/util/sdk_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SDK version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version =
        RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec)![1];
    expect(SdkInfo.getPackageInformation().sdkVersion, version);
  });
}
