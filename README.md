# VIEGO Customer

Locations 27/10: Tài khoản → Địa chỉ đã lưu supports private address create/edit/archive, nationwide province/ward selection, map pin/drag and explicit manual confirmation. Coordinates may be omitted when saving an address. Run `flutter pub get` with the repo lockfile; flutter_map 8.2.2 is compatible with the current Flutter 3.35.2/Dart 3.9.0 SDK. [Dataset/map setup and source import](../../TransConnect-Backend/docs/reference/locations-setup.md), [API contract](../../TransConnect-Docs/05-api/endpoints/locations-endpoints.md). Live SQL Server/tile/device acceptance is tracked separately.

Independent Flutter customer application for TransConnect. Android/iOS scaffolds and web preview are included. No sibling source dependency, Git repository initialization, or remote is required.

## Features

Customer registration/login; optional phone; email verification/resend; password recovery/reset; secure persisted sessions; serialized rotating refresh; current identity; logout with server revocation and local cleanup. Vietnamese light UI follows VIEGO crimson/gold grouped surfaces and floating navigation. Home introduces three planned transport services. Orders explicitly states booking is unavailable.

The backend has no customer trip search, booking, payments or order APIs. Google UI needs platform OAuth configuration and remains deferred. Updated 20/10: Account → edit name/phone, change current password and select an avatar using image_picker 1.2.2; upload goes through the authenticated backend to Cloudinary. Changing password clears the local session after BE revokes refresh tokens; a wrong current password displays a field error and retains the session.

The backend needs Cloudinary local credentials; no cloud secret is embedded in the app. PNG/JPEG/WebP up to 5 MiB are accepted by the server. iOS includes the gallery usage description; native gallery/device behavior needs live acceptance. Reference: [image_picker](https://pub.dev/packages/image_picker/versions/1.2.2). Test steps/results are in [current test](../../TransConnect-Backend/docs/current-test.md) and [tracker](../../TransConnect-Docs/00-project/progress-tracker.md#closure-implementation-20-10).

## Run

Flutter 3.35.2 / Dart 3.9 or compatible newer SDK:

    flutter pub get
    flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5267

Android emulator reaches the host through 10.0.2.2. For web/iOS simulator use localhost where appropriate. Physical devices require a reachable LAN host/backend binding. Confirm backend port in launchSettings.json.

    flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5267
    flutter analyze
    flutter test
    flutter build web --dart-define=API_BASE_URL=https://your-api.example

No secrets belong in dart-define. Use HTTPS in production. Android HTTP is enabled only in debug/profile manifests; iOS local HTTP requires debug ATS configuration or trusted HTTPS. Web secure storage requires HTTPS or localhost; allow the preview origin in backend CORS. App bundle identifiers are starter com.transconnect values; configure owned IDs/signing before distribution. Native iOS builds require macOS/Xcode. Android release signing is the generated debug placeholder and must be replaced before publishing. Generated launcher assets are placeholders.

## Android emulator freezes / black screen

24/10 recovery: Android guest reboot alone did not resolve the slow splash/launch timeout. Disabling Impeller alone also timed out. Launching the installed debug app with Impeller disabled **and Flutter software rendering enabled** subsequently displayed the UI and allowed Home → Orders navigation. This is a temporary recovery path, not proof of the underlying emulator/GPU cause. To reproduce from this repo after the emulator boots:

```powershell
flutter run -d emulator-5554 --no-enable-impeller --enable-software-rendering --dart-define=API_BASE_URL=http://10.0.2.2:5267
```

The flags apply to this run; no production renderer setting was changed. Start the backend first: the recovered UI showed a connection timeout and the host localhost:5267 probe was unreachable during this investigation.

An `adb ... device offline` message during startup is not by itself an application crash. Check `adb devices -l` and `adb -s emulator-5554 shell getprop sys.boot_completed` after boot; expect `device` and `1`. Use platform-tools from the same Android SDK as the emulator.

For the reported Quick Boot/SurfaceSyncGroup issue, stop the Flutter run, close the emulator, then choose **Cold Boot Now** for the existing AVD in Android Studio Device Manager. Keep its data; do not use Wipe Data. Relaunch the app and test interaction/background/foreground. If the freeze persists, stop the emulator and change its Graphics setting from Hardware/Host to Software, then cold boot again. Change one setting per trial so the result remains attributable. Software graphics is a diagnostic fallback, not a confirmed fix or performance guarantee.

On this machine the AVD entry is named `viego` (its data directory is `Pixel_6a.avd`). A command-line cold boot alternative, from PowerShell after closing that emulator:

```powershell
$androidSdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
$env:ANDROID_AVD_HOME = Join-Path $env:USERPROFILE '.android/avd'
& "$androidSdk/platform-tools/adb.exe" start-server
& "$androidSdk/emulator/emulator.exe" -avd viego -no-snapshot
```

`-no-snapshot` avoids loading/saving Quick Boot state and preserves user data. In another terminal run `flutter run -d emulator-5554` after boot; use the actual serial from `adb devices` if different. If cold boot alone fails, add `-gpu swiftshader_indirect` for the next attempt (listed by the installed emulator 36.3.10 help); do not change persistent AVD settings while it runs.

Reference: [Android emulator command line](https://developer.android.com/studio/run/emulator-commandline), [troubleshooting](https://developer.android.com/studio/run/emulator-troubleshooting). The 24/10 investigation confirmed slow launch and surface timeouts, but not the root cause of the full black-screen incident. Evidence/acceptance stays in the project tracker and backend current-test.md.

## Layout

See [ARCHITECTURE.md](ARCHITECTURE.md) for the current feature structure and coding rules, and [AGENTS.md](AGENTS.md) for contributor instructions.

- `app`: bootstrap, navigation and controller composition.
- `core`: transport, typed decoding, session lifecycle and secure storage.
- `features`: typed models, repositories, controllers and presentation.
- `shared`: theme, reusable widgets and validation.
- `scripts/Check.ps1`: format check, analyze and tests; optional `-NoRestore`.

Local API defaults: Android native/emulator `http://10.0.2.2:5267`; web/desktop/iOS simulator `http://localhost:5267`. Override with `--dart-define=API_BASE_URL=...` for a real device or deployment. Both apps use the same backend; their account groups and storage keys remain separate.

## Validation

Foundation verification (18/10/2026): static analysis and 17 tests passed using a writable copy of the installed SDK. Native builds and live backend/email E2E were not performed.

Run all checks: `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Check.ps1`.

## Tìm địa điểm và giao diện — 01/11/2026

Màn hình Địa điểm tìm tên/địa chỉ trong danh mục VieGo công bố, xem chi tiết/tọa độ và mở Google Maps/chỉ đường/ứng dụng khác. Giữ nghiệp vụ tài khoản hiện có; chưa mở đặt/nhận chuyến. Tọa độ không đổi khi tạo link; ứng dụng bản đồ quyết định đường đi.

Android: navigation bar cho điện thoại, rail cho màn hình rộng, light/dark theo hệ thống. Kiểm tra `powershell -ExecutionPolicy Bypass -File scripts/Check.ps1`; chạy thực `flutter run`, preview fixture riêng `flutter run -t tool/preview.dart`. Xem tracker Docs để biết bằng chứng và giới hạn live/iOS.
