const { remote } = require("webdriverio");

function requireOneOf(names) {
  for (const name of names) {
    if (process.env[name]) {
      return process.env[name];
    }
  }
  return null;
}

async function main() {
  const appiumUrl = process.env.APPIUM_URL || "http://127.0.0.1:4723";
  const deviceName = process.env.ANDROID_DEVICE_NAME || "Android Device";
  const platformVersion = process.env.ANDROID_PLATFORM_VERSION;
  const udid = process.env.ANDROID_UDID;

  // Provide either APP_PATH or both APP_PACKAGE + APP_ACTIVITY.
  const appPath = requireOneOf(["APP_PATH", "ANDROID_APP_PATH"]);
  const appPackage = requireOneOf(["APP_PACKAGE", "ANDROID_APP_PACKAGE"]);
  const appActivity = requireOneOf(["APP_ACTIVITY", "ANDROID_APP_ACTIVITY"]);

  if (!appPath && !(appPackage && appActivity)) {
    throw new Error(
      "Set APP_PATH, or set APP_PACKAGE and APP_ACTIVITY before running this test."
    );
  }

  const capabilities = {
    platformName: "Android",
    "appium:automationName": "UiAutomator2",
    "appium:deviceName": deviceName,
    "appium:newCommandTimeout": 120
  };

  if (platformVersion) {
    capabilities["appium:platformVersion"] = platformVersion;
  }
  if (udid) {
    capabilities["appium:udid"] = udid;
  }
  if (appPath) {
    capabilities["appium:app"] = appPath;
  } else {
    capabilities["appium:appPackage"] = appPackage;
    capabilities["appium:appActivity"] = appActivity;
  }

  let driver;
  try {
    driver = await remote({
      hostname: new URL(appiumUrl).hostname,
      port: Number(new URL(appiumUrl).port || 4723),
      path: new URL(appiumUrl).pathname || "/",
      logLevel: "info",
      capabilities
    });

    // Session smoke check: get current package and keep app open briefly.
    const currentPackage = await driver.getCurrentPackage();
    console.log(`[smoke] Session started. Current package: ${currentPackage}`);
    await driver.pause(2000);
    console.log("[smoke] PASS");
  } finally {
    if (driver) {
      await driver.deleteSession();
    }
  }
}

main().catch((err) => {
  console.error("[smoke] FAIL:", err.message);
  process.exit(1);
});
