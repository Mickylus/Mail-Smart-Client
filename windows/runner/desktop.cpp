#include "desktop.h"

#include <flutter/standard_method_codec.h>
#include <windowsx.h>

#include "resource.h"

namespace {

using flutter::EncodableMap;
using flutter::EncodableValue;

constexpr UINT kIconMessage = WM_APP + 1;
constexpr UINT kOpenCommand = 1;
constexpr UINT kQuitCommand = 2;

constexpr const wchar_t kRunKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
// Qui Gestione attività segna le app che l'utente ha disattivato.
constexpr const wchar_t kApprovedKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved"
    L"\\Run";

UINT ShowMessage() {
  static const UINT message = RegisterWindowMessageW(MAIL_SMART_ID L".Show");
  return message;
}

UINT QuitMessage() {
  static const UINT message = RegisterWindowMessageW(MAIL_SMART_ID L".Quit");
  return message;
}

// Explorer lo manda quando riparte: le icone vanno rimesse.
UINT TaskbarCreatedMessage() {
  static const UINT message = RegisterWindowMessageW(L"TaskbarCreated");
  return message;
}

std::wstring ToWide(const std::string& text) {
  const int size = MultiByteToWideChar(CP_UTF8, 0, text.data(),
                                       static_cast<int>(text.size()), nullptr,
                                       0);
  std::wstring wide(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      wide.data(), size);
  return wide;
}

bool GetAutostart() {
  if (RegGetValueW(HKEY_CURRENT_USER, kRunKey, MAIL_SMART_ID, RRF_RT_REG_SZ,
                   nullptr, nullptr, nullptr) != ERROR_SUCCESS) {
    return false;
  }
  BYTE state[12] = {};
  DWORD size = sizeof(state);
  const LSTATUS found =
      RegGetValueW(HKEY_CURRENT_USER, kApprovedKey, MAIL_SMART_ID,
                   RRF_RT_REG_BINARY, nullptr, state, &size);
  // Dispari = disattivata dall'utente.
  return found != ERROR_SUCCESS || (state[0] & 1) == 0;
}

bool SetAutostart(bool enabled) {
  RegDeleteKeyValueW(HKEY_CURRENT_USER, kApprovedKey, MAIL_SMART_ID);
  if (!enabled) {
    const LSTATUS result =
        RegDeleteKeyValueW(HKEY_CURRENT_USER, kRunKey, MAIL_SMART_ID);
    return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
  }
  wchar_t path[MAX_PATH];
  const DWORD length = GetModuleFileNameW(nullptr, path, MAX_PATH);
  if (length == 0 || length == MAX_PATH) {
    return false;
  }
  const std::wstring command =
      L"\"" + std::wstring(path, length) + L"\" " + ToWide(kBackgroundArgument);
  return RegSetKeyValueW(
             HKEY_CURRENT_USER, kRunKey, MAIL_SMART_ID, REG_SZ,
             command.c_str(),
             static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t))) ==
         ERROR_SUCCESS;
}

}  // namespace

bool ClaimSingleInstance(bool quit) {
  // Resta aperto fino alla fine del processo.
  HANDLE mutex = CreateMutexW(nullptr, TRUE, MAIL_SMART_ID L".Instance");
  if (GetLastError() != ERROR_ALREADY_EXISTS) {
    return !quit;
  }
  // La prima copia può non avere ancora creato la finestra.
  HWND window = nullptr;
  for (int i = 0; i < 50 && window == nullptr; ++i) {
    window = FindWindowW(MAIL_SMART_ID, nullptr);
    if (window == nullptr) {
      Sleep(100);
    }
  }
  if (window != nullptr) {
    DWORD process = 0;
    GetWindowThreadProcessId(window, &process);
    AllowSetForegroundWindow(process);
    PostMessageW(window, quit ? QuitMessage() : ShowMessage(), 0, 0);
  }
  if (quit && mutex != nullptr) {
    // Può aspettare la fine di un invio.
    WaitForSingleObject(mutex, 20000);
  }
  return false;
}

Desktop::Desktop(HWND window, flutter::BinaryMessenger* messenger,
                 std::function<void()> on_show)
    : window_(window), on_show_(std::move(on_show)) {
  AddIcon();
  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "mail_smart/desktop",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const std::string& method = call.method_name();
    const bool* flag = std::get_if<bool>(call.arguments());
    if (method == "show") {
      Show();
      result->Success();
    } else if (method == "isForeground") {
      result->Success(EncodableValue(IsWindowVisible(window_) &&
                                     GetForegroundWindow() == window_));
    } else if (method == "version") {
      result->Success(EncodableValue(std::string(FLUTTER_VERSION)));
    } else if (method == "setCloseToTray" && flag != nullptr) {
      close_to_tray_ = *flag;
      result->Success();
    } else if (method == "getAutostart") {
      result->Success(EncodableValue(GetAutostart()));
    } else if (method == "setAutostart" && flag != nullptr) {
      if (SetAutostart(*flag)) {
        result->Success();
      } else {
        result->Error("registry", "Run key not writable");
      }
    } else if (method == "setLabels") {
      const auto* labels = std::get_if<EncodableMap>(call.arguments());
      if (labels != nullptr) {
        open_label_ =
            ToWide(std::get<std::string>(labels->at(EncodableValue("open"))));
        quit_label_ =
            ToWide(std::get<std::string>(labels->at(EncodableValue("quit"))));
      }
      result->Success();
    } else if (method == "minimize") {
      ShowWindow(window_, SW_MINIMIZE);
      result->Success();
    } else if (method == "toggleMaximize") {
      ShowWindow(window_, IsZoomed(window_) ? SW_RESTORE : SW_MAXIMIZE);
      result->Success();
    } else if (method == "isMaximized") {
      result->Success(EncodableValue(IsZoomed(window_) != 0));
    } else if (method == "close") {
      PostMessageW(window_, WM_CLOSE, 0, 0);
      result->Success();
    } else if (method == "startDrag" || method == "startResize") {
      // Windows sposta o ridimensiona la finestra come dalla sua barra.
      const int* edge = std::get_if<int>(call.arguments());
      const WPARAM hit = method == "startDrag" ? HTCAPTION
                         : edge != nullptr     ? *edge
                                               : HTTOP;
      result->Success();
      ReleaseCapture();
      SendMessageW(window_, WM_NCLBUTTONDOWN, hit, 0);
    } else {
      result->NotImplemented();
    }
  });
  // Ricalcola il bordo: la barra del titolo la disegna l'app.
  SetWindowPos(window_, nullptr, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE |
                   SWP_FRAMECHANGED);
}

Desktop::~Desktop() { Shell_NotifyIconW(NIM_DELETE, &icon_); }

void Desktop::AddIcon() {
  icon_.cbSize = sizeof(icon_);
  icon_.hWnd = window_;
  icon_.uID = 1;
  icon_.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
  icon_.uCallbackMessage = kIconMessage;
  if (icon_.hIcon == nullptr) {
    icon_.hIcon = static_cast<HICON>(
        LoadImageW(GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON),
                   IMAGE_ICON, GetSystemMetrics(SM_CXSMICON),
                   GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR));
  }
  wcscpy_s(icon_.szTip, L"Mail Smart");
  Shell_NotifyIconW(NIM_ADD, &icon_);
  icon_.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &icon_);
}

void Desktop::Show() {
  ShowWindow(window_, IsIconic(window_) ? SW_RESTORE : SW_SHOW);
  SetForegroundWindow(window_);
  on_show_();
}

void Desktop::ShowMenu(int x, int y) {
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, kOpenCommand, open_label_.c_str());
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kQuitCommand, quit_label_.c_str());
  SetMenuDefaultItem(menu, kOpenCommand, FALSE);
  // Senza, il menu non si chiude cliccando altrove.
  SetForegroundWindow(window_);
  const UINT command =
      TrackPopupMenu(menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON, x, y,
                     0, window_, nullptr);
  PostMessageW(window_, WM_NULL, 0, 0);
  DestroyMenu(menu);
  if (command == kOpenCommand) {
    Show();
  } else if (command == kQuitCommand) {
    channel_->InvokeMethod("quit", nullptr);
  }
}

std::optional<LRESULT> Desktop::HandleMessage(UINT message, WPARAM wparam,
                                              LPARAM lparam) {
  // Niente barra del titolo di Windows: restano i bordi per ridimensionare.
  // Ingrandita, la finestra sborda dallo schermo dello spessore del bordo.
  if (message == WM_NCCALCSIZE && wparam != 0) {
    auto* params = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam);
    const LONG top = params->rgrc[0].top;
    DefWindowProcW(window_, message, wparam, lparam);
    params->rgrc[0].top = top;
    if (IsZoomed(window_)) {
      const UINT dpi = GetDpiForWindow(window_);
      params->rgrc[0].top += GetSystemMetricsForDpi(SM_CYFRAME, dpi) +
                             GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
    }
    return 0;
  }
  if (message == WM_SIZE && wparam != SIZE_MINIMIZED) {
    const bool maximized = wparam == SIZE_MAXIMIZED;
    if (maximized != maximized_) {
      maximized_ = maximized;
      channel_->InvokeMethod("maximized",
                             std::make_unique<EncodableValue>(maximized));
    }
  }
  if (message == kIconMessage) {
    switch (LOWORD(lparam)) {
      case NIN_SELECT:
      case NIN_KEYSELECT:
        Show();
        break;
      case WM_CONTEXTMENU:
        ShowMenu(GET_X_LPARAM(wparam), GET_Y_LPARAM(wparam));
        break;
    }
    return 0;
  }
  if (message == ShowMessage()) {
    Show();
    return 0;
  }
  if (message == QuitMessage()) {
    channel_->InvokeMethod("quit", nullptr);
    return 0;
  }
  if (message == TaskbarCreatedMessage()) {
    AddIcon();
    return 0;
  }
  if (message == WM_CLOSE && close_to_tray_) {
    ShowWindow(window_, SW_HIDE);
    channel_->InvokeMethod("hidden", nullptr);
    return 0;
  }
  // L'installer chiude l'app per aggiornarla: nascondersi non basta.
  if (message == WM_ENDSESSION && wparam != 0 &&
      (lparam & ENDSESSION_CLOSEAPP) != 0) {
    PostQuitMessage(0);
    return 0;
  }
  return std::nullopt;
}
