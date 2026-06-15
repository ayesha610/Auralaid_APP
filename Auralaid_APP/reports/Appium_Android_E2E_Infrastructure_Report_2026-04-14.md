# Appium Android E2E Infrastructure — Technical Report

| Field | Value |
|--------|--------|
| **Report ID** | `AUR-APPIUM-2026-04-14-001` |
| **Project** | `auralaid_mobile` |
| **Workstream** | Mobile automation infrastructure (Android) |
| **Report date** | 2026-04-14 |
| **Status** | **Closed — smoke test PASS** |
| **Classification** | Internal engineering / QA |

---

## 1. Executive summary

This engagement established **Appium 3.x** with the **UiAutomator2** driver on Windows, added a **minimal WebdriverIO-based smoke harness** under `appium/`, resolved environment and toolchain gaps (PowerShell, Android SDK, Java, Flutter CLI, emulator stability), fixed a **blocking Dart compile error** in the application, produced a **debug APK**, and **verified** an end-to-end session: install/launch via `app-debug.apk`, assert foreground package **`com.example.auralaid_mobile`**, and tear down the session successfully.

**Outcome:** Infrastructure is suitable for continued Android UI automation; repeatable runbook is documented in Section 6.

---

## 2. Scope and objectives

### 2.1 In scope

- Global installation of Appium and Android automation driver (`uiautomator2`).
- Project-local Node test package with a single **smoke** script targeting the Flutter Android debug artifact.
- Windows PowerShell operational guidance (execution policy, `.cmd` shims).
- Emulator AVD identification and launch; ADB connectivity validation.
- Environment variables required by Appium server and Android tooling (`JAVA_HOME`, `ANDROID_HOME` / `ANDROID_SDK_ROOT`).
- Unblocking **`flutter build apk --debug`** for artifact generation.
- One successful **POST /session** → **execute** → **DELETE /session** cycle.

### 2.2 Out of scope (this report cycle)

- iOS / XCUITest driver setup.
- CI pipeline integration (GitHub Actions, Azure DevOps, etc.).
- Full regression suite or Page Object Model refactor.
- Production signing / release APK automation.

---

## 3. Deliverables (repository artifacts)

| Path | Purpose |
|------|---------|
| `appium/package.json` | Declares `webdriverio` dependency and `npm run test:smoke` script. |
| `appium/smoke.android.js` | Creates UiAutomator2 session; supports `APP_PATH` or `APP_PACKAGE` + `APP_ACTIVITY`; optional `ANDROID_UDID`, `APPIUM_URL`. |
| `appium/README.md` | Operator quick-start for local smoke execution. |
| `reports/Appium_Android_E2E_Infrastructure_Report_2026-04-14.md` | This document. |

### 3.1 Application change (build unblock)

| File | Change summary |
|------|----------------|
| `lib/screens/bio_health_monitor.dart` | Corrected missing closing parenthesis on `Expanded(child: _VitalCard(...))` in the skin temperature row — **syntax error** that prevented `assembleDebug`. |

---

## 4. Environment matrix (verified / inferred)

| Component | Detail |
|-----------|--------|
| **Host OS** | Windows 10.0.26200 |
| **Shell** | Windows PowerShell |
| **Node / npm** | Used via `npm.cmd` to avoid `npm.ps1` execution policy blocks. |
| **Appium** | v3.3.0 |
| **UiAutomator2 driver** | v7.1.2 (`automationName: UiAutomator2`) |
| **Appium server URL** | `http://127.0.0.1:4723/` |
| **Android SDK** | `C:\Users\shahz\AppData\Local\Android\Sdk` |
| **ADB** | `%ANDROID_SDK_ROOT%\platform-tools\adb.exe` |
| **Emulator binary** | `%ANDROID_SDK_ROOT%\emulator\emulator.exe` |
| **AVD name** | `Medium_Phone_API_36.1` |
| **Emulator API** | Android 36.1 (Google APIs Playstore, x86_64) |
| **Java (JBR)** | OpenJDK **21.0.9** — `C:\Program Files\Android\Android Studio\jbr` |
| **Flutter SDK** | `C:\Users\shahz\Documents\flutter\bin\flutter.bat` — Flutter **3.38.5** stable, Dart **3.10.4** |
| **Android applicationId** | `com.example.auralaid_mobile` (from `android/app/build.gradle.kts`) |
| **Debug APK (post-build)** | `build\app\outputs\flutter-apk\app-debug.apk` |

### 4.1 Persistent user environment (`setx`)

The following were applied for **future** login sessions (not retroactive to already-open terminals):

```text
JAVA_HOME=C:\Program Files\Android\Android Studio\jbr
ANDROID_HOME=C:\Users\shahz\AppData\Local\Android\Sdk
ANDROID_SDK_ROOT=C:\Users\shahz\AppData\Local\Android\Sdk
```

**Recommendation:** Append SDK tool directories to user `PATH` once (non-destructive), e.g. `platform-tools` and `emulator`, or continue using fully qualified paths in scripts/CI.

---

## 5. Issue register and resolutions

| ID | Symptom | Root cause | Resolution |
|----|---------|------------|------------|
| **IR-001** | `npm.ps1` / `appium.ps1` cannot be loaded | PowerShell execution policy | Use **`npm.cmd`**, **`appium.cmd`**, or relax policy for current user (`RemoteSigned`). |
| **IR-002** | `ECONNREFUSED` on `127.0.0.1:4723` | Appium server not running | Start **`appium.cmd`**; keep process alive during client runs. |
| **IR-003** | `Neither ANDROID_HOME nor ANDROID_SDK_ROOT` | Variables unset for **Appium server** child process | Export vars in **Appium terminal** before launch; restart Appium after change. |
| **IR-004** | No connected Android device | Emulator off / ADB empty | Boot AVD; `adb devices` must list `device`. |
| **IR-005** | `adb` / `emulator` not recognized | `PATH` missing SDK dirs | Prepend `platform-tools` and `emulator` or invoke full paths. |
| **IR-006** | Emulator `offline` / layered window errors | Host GPU / snapshot instability | Launch with **`-gpu swiftshader_indirect`**, **`-no-snapshot-load`** or **`-wipe-data`**; avoid concurrent writable AVDs (`FATAL: multiple emulators same AVD`). |
| **IR-007** | Package/activity session errors | App not pre-installed | Use **`APP_PATH`** to debug APK after `flutter build apk --debug`. |
| **IR-008** | `flutter` not found | Flutter not on default `PATH` | Use full path: `C:\Users\shahz\Documents\flutter\bin\flutter.bat`. |
| **IR-009** | `flutter build apk --debug` failed | Dart syntax: unmatched `(` in `bio_health_monitor.dart` | Fixed `Expanded` / `_VitalCard` closing parentheses. |
| **IR-010** | Cannot verify APK signature / `java.exe` not found | `JAVA_HOME` unset for Appium | Point **`JAVA_HOME`** to Android Studio **JBR**; add **`%JAVA_HOME%\bin`** to `PATH` before **`appium.cmd`**. |

---

## 6. Standard operating procedure (SOP)

### 6.1 Terminal A — Appium server

```powershell
$env:JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
$env:ANDROID_HOME="C:\Users\shahz\AppData\Local\Android\Sdk"
$env:ANDROID_SDK_ROOT="C:\Users\shahz\AppData\Local\Android\Sdk"
$env:Path += ";$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:ANDROID_HOME\emulator"

appium.cmd
```

Wait for: `Welcome to Appium` and listener on `4723`.

### 6.2 Emulator (if not already running)

```powershell
& "$env:ANDROID_SDK_ROOT\emulator\emulator.exe" -avd "Medium_Phone_API_36.1" -gpu swiftshader_indirect
```

Confirm:

```powershell
& "$env:ANDROID_SDK_ROOT\platform-tools\adb.exe" devices -l
```

### 6.3 Build debug APK (when Dart sources change)

```powershell
cd C:\Users\shahz\Documents\auralaid_mobile
& "C:\Users\shahz\Documents\flutter\bin\flutter.bat" build apk --debug
```

### 6.4 Terminal B — Smoke test

```powershell
cd C:\Users\shahz\Documents\auralaid_mobile\appium
$env:ANDROID_UDID="emulator-5554"
$env:APP_PATH="C:\Users\shahz\Documents\auralaid_mobile\build\app\outputs\flutter-apk\app-debug.apk"
npm.cmd run test:smoke
```

**Expected:** log contains `[smoke] PASS` after reporting current package `com.example.auralaid_mobile`.

---

## 7. Test execution evidence (2026-04-14)

| Step | Evidence |
|------|----------|
| Session creation | `POST http://127.0.0.1:4723/session` succeeded (session id assigned). |
| Foreground package | `mobile: getCurrentPackage` → **`com.example.auralaid_mobile`** |
| Assertion | Console: **`[smoke] Session started. Current package: com.example.auralaid_mobile`** |
| Result | **`[smoke] PASS`** |
| Teardown | `DELETE .../session/<id>` completed (`RESULT null`). |

---

## 8. Risks and recommendations

| Risk | Mitigation |
|------|------------|
| **Split-terminal env drift** | Document SOP; prefer **`setx`** + new shells or a single **`start-appium.ps1`** script that exports all vars then launches Appium. |
| **Emulator GPU fragility on Intel iGPU** | Default to **SwiftShader** for CI/local stability; use hardware GLES only when profiling UI performance. |
| **Placeholder `applicationId`** | `com.example.auralaid_mobile` is suitable for dev only; plan a **production namespace** before store release. |
| **Smoke test depth** | Current check is **package-level** only; add **Semantics / `Key`** assertions in Flutter and map to **accessibility id** / **resource-id** strategy for meaningful UI regression. |

---

## 9. Appendix A — Capability contract (smoke client)

| Capability / env | Role |
|--------------------|------|
| `platformName: Android` | Platform selector |
| `appium:automationName: UiAutomator2` | Driver binding |
| `appium:udid` (from `ANDROID_UDID`) | Targets specific device/emulator |
| `appium:app` (from `APP_PATH`) | Installs/launches APK |
| `appium:deviceName` | Cosmetic label for grid naming |
| `APPIUM_URL` | Optional override (default `http://127.0.0.1:4723`) |

---

## 10. Appendix B — Document control

| Version | Date | Author | Notes |
|---------|------|--------|--------|
| 1.0 | 2026-04-14 | Engineering (automated session log) | Initial infrastructure report after PASS smoke. |

---

*End of report*
