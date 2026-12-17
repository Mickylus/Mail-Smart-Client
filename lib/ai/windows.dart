import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

@Native<Int32 Function(Pointer<Uint8>)>(
  symbol: 'GetSystemPowerStatus',
  isLeaf: true,
)
external int _getSystemPowerStatus(Pointer<Uint8> status);

@Native<Int32 Function(Uint32)>(
  symbol: 'IsProcessorFeaturePresent',
  isLeaf: true,
)
external int _isProcessorFeaturePresent(int feature);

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

/// llama.cpp richiede un processore con AVX2 (dal 2013 circa): senza, il
/// programma si chiuderebbe di colpo.
bool canRunModel() {
  if (!Platform.isWindows) return false;
  try {
    const avx2 = 40; // PF_AVX2_INSTRUCTIONS_AVAILABLE
    return _isProcessorFeaturePresent(avx2) != 0;
  } catch (_) {
    return false;
  }
}
