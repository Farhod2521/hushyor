import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/app/app_config.dart';

void main() {
  test('sozlamalardagi versiya pubspec bilan bir xil', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('\nversion: $appVersion+'));
  });
}
