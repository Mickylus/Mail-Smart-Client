import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

@Native<Int32 Function(Pointer<Uint8>)>(
  symbol: 'GetSystemPowerStatus',
  isLeaf: true,
)
external int _getSystemPowerStatus(Pointer<Uint8> status);

/// Vero se il computer sta andando a batteria.
bool isOnBattery() {
  if (!Platform.isWindows) return false;
  try {
    // SYSTEM_POWER_STATUS: il primo byte vale 0 senza alimentatore.
    final status = Uint8List(12);
    return _getSystemPowerStatus(status.address) != 0 && status[0] == 0;
  } catch (_) {
    return false;
  }
}
