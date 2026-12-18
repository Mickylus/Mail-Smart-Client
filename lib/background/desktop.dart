import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';

/// Finestra, icona nell'area di notifica e avvio con Windows. La parte nativa
/// è in windows/runner/desktop.cpp. Finché [init] non riesce (altri sistemi,
/// test) non fa nulla.
class Desktop extends ChangeNotifier {
  static Desktop instance = Desktop();

  static const channel = MethodChannel('mail_smart/desktop');
  static const _closeKey = 'close_to_tray';
  static const _hintKey = 'tray_hint_shown';

  bool _available = false;
  bool get available => _available;

  bool _closeToTray = true;

  /// Vero: la X nasconde la finestra. Falso: termina l'app.
  bool get closeToTray => _closeToTray;

  bool _autostart = false;

  /// L'app parte, nascosta, insieme a Windows.
  bool get autostart => _autostart;

  bool _maximized = false;

  /// La finestra occupa tutto lo schermo (pulsante "Ingrandisci").
  bool get maximized => _maximized;

  Future<void> minimize() => _invoke('minimize');
  Future<void> toggleMaximize() => _invoke('toggleMaximize');

  /// Come la X di Windows: nasconde o chiude, secondo le impostazioni.
  Future<void> close() => _invoke('close');

  /// Sposta la finestra trascinandola dalla barra in alto dell'app.
  Future<void> startDrag() => _invoke('startDrag');

  /// Ridimensiona dal bordo superiore (12 = HTTOP).
  Future<void> startResizeTop() => _invoke('startResize', 12);

  /// La finestra è stata nascosta con la X per la prima volta.
  VoidCallback? onFirstHide;

  Future<void> init() async {
    if (!Platform.isWindows) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _closeToTray = prefs.getBool(_closeKey) ?? true;
      _autostart = await channel.invokeMethod<bool>('getAutostart') ?? false;
      channel.setMethodCallHandler(_onCall);
      await channel.invokeMethod<void>('setCloseToTray', _closeToTray);
      _maximized = await channel.invokeMethod<bool>('isMaximized') ?? false;
      _available = true;
      await updateLabels();
      notifyListeners();
    } catch (e) {
      debugPrint('Icona nell\'area di notifica non disponibile: $e');
    }
  }

  /// Testi del menu dell'icona, nella lingua dell'app.
  Future<void> updateLabels() =>
      _invoke('setLabels', {'open': tr.trayOpen, 'quit': tr.trayQuit});

  Future<void> setCloseToTray(bool value) async {
    _closeToTray = value;
    notifyListeners();
    await _invoke('setCloseToTray', value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_closeKey, value);
  }

  Future<void> setAutostart(bool value) async {
    await _invoke('setAutostart', value);
    // Conta ciò che Windows ha davvero salvato.
    await refreshAutostart();
  }

  /// L'utente può cambiarlo anche da Gestione attività.
  Future<void> refreshAutostart() async {
    _autostart = await _invoke<bool>('getAutostart') ?? false;
    notifyListeners();
  }

  /// Riporta la finestra in primo piano.
  Future<void> show() => _invoke('show');

  /// Versione scritta nell'eseguibile, per esempio "1.2.0+34".
  Future<String> version() async => await _invoke<String>('version') ?? '';

  Future<bool> isForeground() async =>
      await _invoke<bool>('isForeground') ?? false;

  /// "Esci": aspetta gli invii in corso. Se uno fallisce si resta aperti.
  Future<void> quit() async {
    final response = await ServicesBinding.instance.exitApplication(
      AppExitType.cancelable,
    );
    if (response == AppExitResponse.cancel) await show();
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    if (!_available) return null;
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } catch (e) {
      debugPrint('$method non riuscito: $e');
      return null;
    }
  }

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'maximized':
        _maximized = call.arguments as bool;
        notifyListeners();
      case 'quit':
        unawaited(quit());
      case 'hidden':
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool(_hintKey) ?? false) return;
        await prefs.setBool(_hintKey, true);
        onFirstHide?.call();
    }
  }
}
