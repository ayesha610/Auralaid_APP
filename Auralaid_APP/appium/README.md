# Appium Android Smoke Test

This folder contains a minimal Appium smoke test for Android.

## 1) Install test dependencies

```bash
npm install
```

## 2) Start Appium server

```bash
appium
```

## 3) Set app launch config (PowerShell examples)

Use either APK path:

```powershell
$env:APP_PATH="C:\path\to\app-debug.apk"
```

Or installed app package + activity:

```powershell
$env:APP_PACKAGE="com.example.auralaid_mobile"
$env:APP_ACTIVITY=".MainActivity"
```

Optional:

```powershell
$env:ANDROID_UDID="emulator-5554"
$env:ANDROID_DEVICE_NAME="Pixel_6_API_34"
$env:APPIUM_URL="http://127.0.0.1:4723"
```

## 4) Run smoke test

```bash
npm run test:smoke
```
