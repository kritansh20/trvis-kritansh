# trvis-kritansh

TRViS (a .NET MAUI app) with its Appium/NUnit UI suite (`TRViS.UITests`) on BrowserStack App Automate.

| | |
| --- | --- |
| Repo | [kritansh20/trvis-kritansh](https://github.com/kritansh20/trvis-kritansh), default branch `main` |
| Project | `trvis-kritansh`, build `trvis-kritansh nightly` |
| Device | Samsung Galaxy Tab A9 Plus, Android 14 |

## Build the app

The suite needs the `UI_TEST` build (test seams compiled in), arm64, with assemblies embedded. The workflow runs only by hand and needs no secrets.

```sh
gh workflow run build-android-apk.yml -R kritansh20/trvis-kritansh --ref main
gh run watch <run id> -R kritansh20/trvis-kritansh
gh run download <run id> -R kritansh20/trvis-kritansh -n trvis-uitest-apk -D ./apk
```

The artifact is kept 7 days. The APK lives in `apk/trvis-uitest.apk` and is never committed.

## Run the suite

`TRViS.UITests/browserstack.yml` names the app, device, project and build; `TRViS.UITests/browserstack.runsettings` passes the platform, app and BrowserStack hub to the tests. Only the credentials come from the environment:

```sh
export BROWSERSTACK_USERNAME=... BROWSERSTACK_ACCESS_KEY=...
cd TRViS.UITests && dotnet test
```

Run it from `TRViS.UITests`: that folder's `global.json` lets the test project build without the app's .NET workloads.

After uploading a new APK, put its `bs://` id in both `browserstack.yml` (`app:`) and `browserstack.runsettings` (`appPath`). App Automate deletes uploads after 30 days.

`./run-failed-build.sh` does the same from the repo root and uploads `apk/trvis-uitest.apk` first. One run takes about 30 minutes. Don't start two `dotnet test` runs on one machine (the BrowserStack adapter shares a temp folder). Results: `TRViS.UITests/TestResults/`.

## Reference server

| | |
| --- | --- |
| Service | `trvis-kritansh-server` on Render, free plan |
| URL | `https://trvis-kritansh-server.onrender.com` (WebSocket: `wss://trvis-kritansh-server.onrender.com`), health check `/health` |
| Code | [kritansh20/trvis-testbed-server](https://github.com/kritansh20/trvis-testbed-server) `main`, auto-deploy |

The free service sleeps after 15 minutes idle; the first request can take about a minute.
