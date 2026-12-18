#ifndef RUNNER_DESKTOP_H_
#define RUNNER_DESKTOP_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <shellapi.h>

#include <functional>
#include <memory>
#include <optional>
#include <string>

// Nome della finestra principale: serve a ritrovare la copia già aperta.
// Nelle build di debug è diverso, così convivono con l'app installata.
#ifdef NDEBUG
#define MAIL_SMART_ID L"MailSmart"
#else
#define MAIL_SMART_ID L"MailSmartDebug"
#endif

// Argomenti della riga di comando.
constexpr const char kBackgroundArgument[] = "--background";
constexpr const char kQuitArgument[] = "--quit";

// Permette una sola copia dell'app. Se ce n'è già una, le chiede di mostrarsi
// (o di chiudersi, con |quit|) e restituisce false.
bool ClaimSingleInstance(bool quit);

// Icona nell'area di notifica, chiusura nascosta, avvio con Windows e
// finestra senza la barra del titolo di Windows: la disegna l'app.
// Parla con lib/background/desktop.dart.
class Desktop {
 public:
  Desktop(HWND window, flutter::BinaryMessenger* messenger,
          std::function<void()> on_show);
  ~Desktop();

  // Messaggi della finestra; nullopt se non la riguardano.
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam,
                                       LPARAM lparam);

 private:
  void AddIcon();
  void ShowMenu(int x, int y);
  void Show();

  HWND window_;
  std::function<void()> on_show_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  NOTIFYICONDATAW icon_ = {};
  bool close_to_tray_ = false;
  bool maximized_ = false;
  std::wstring open_label_ = L"Mail Smart";
  std::wstring quit_label_ = L"Quit";
};

#endif  // RUNNER_DESKTOP_H_
