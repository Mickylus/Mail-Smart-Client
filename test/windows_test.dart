import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mail_smart_client/ai/windows.dart';

void main() {
  test('le chiamate a Windows rispondono', () {
    // Il valore dipende dal computer: conta che non ci siano errori.
    expect(isOnBattery(), isA<bool>());
    expect(canRunModel(), Platform.isWindows);
  }, skip: !Platform.isWindows);
}
