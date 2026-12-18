# trvis-kritansh: a copy of Ajay's seeded TRViS setup

TRViS (a .NET MAUI app) with its Appium/NUnit UI suite (`TRViS.UITests`) on BrowserStack App Automate. This repo copies [ajayk-droid/TRViS](https://github.com/ajayk-droid/TRViS) `seeded-nightly` at `fbefe01`, so one App Automate build fails the way his `trvis-nightly #1` did (24 failing tests).

| | |
| --- | --- |
| Repo | [kritansh20/trvis-kritansh](https://github.com/kritansh20/trvis-kritansh) (fork of ajayk-droid/TRViS), default branch `main` |
| `clean` | Green baseline: upstream TRViS (`b3b250a`) plus Ajay's App Automate setup up to `a4c8de9`, plus one commit that sets project `trvis-kritansh` and ignores `apk/` |
| `seeded-nightly` | `clean` plus **one commit** with every change from `a4c8de9` to `fbefe01` (17 commits squashed, listed in the commit message), this doc and `run-failed-build.sh` |
| `main` | Ajay's history up to `fbefe01` with each of his 17 seeding commits kept separate, plus the project and build names, `.gitignore` (`apk/`), this doc and the run script. Same tree as `seeded-nightly`. Build runs start here and their fix PRs target `main` |
| PR | `seeded-nightly` → `clean` shows the seeding as that one commit |
| Project | `trvis-kritansh` (`browserstack.yml` and the `BS_PROJECT_NAME` default in `AppiumConfig.cs`); build `trvis-kritansh nightly` |
| Device | Samsung Galaxy Tab A9 Plus, Android 14 (Ajay's `c32f88e`) |

The tree of `seeded-nightly` equals `fbefe01` apart from the project and build names, `.gitignore` (`apk/`), this doc and the run script.

## Why the baseline is `a4c8de9`

- `7236195` is the commit that made the Android suite green on App Automate.
- `c4a383f` comments out 5 tests that take over a minute on a remote device. They stay commented out at `fbefe01`, so they are not part of the seeding; starting from `7236195` would turn them into a seeded change that hides 5 tests.
- `a4c8de9` only adds `.github/workflows/build-android-apk.yml`, so `clean` can build its own APK. The suite is the same as at `c4a383f`.
- Everything after `a4c8de9` (`1197561` onward) is seeding: product bugs, test bugs, environment faults and the device change.

## Build the app

The suite needs the `UI_TEST` build (test seams compiled in), arm64, with assemblies embedded. The workflow runs only by hand and writes a placeholder `Google-services.json` itself, so it needs no secrets.

```sh
gh workflow run build-android-apk.yml -R kritansh20/trvis-kritansh --ref main
gh run watch <run id> -R kritansh20/trvis-kritansh
gh run download <run id> -R kritansh20/trvis-kritansh -n trvis-uitest-apk -D ./apk
```

The artifact is kept 7 days. The APK lives in `apk/trvis-uitest.apk` and is never committed. Run [`49514440373`](https://github.com/kritansh20/trvis-kritansh/actions/runs/49514440373) built it from the seed commit before this doc and the run script were added to it; the app and test code are the same.

Upload (the run script does this):

```sh
curl -u "$BROWSERSTACK_USERNAME:$BROWSERSTACK_ACCESS_KEY" -X POST https://api-cloud.browserstack.com/app-automate/upload \
  -F "file=@apk/trvis-uitest.apk" -F "custom_id=trvis-kritansh"
```

## Run the failing build

```sh
BROWSERSTACK_USERNAME=... BROWSERSTACK_ACCESS_KEY=... ./run-failed-build.sh
```

`run-failed-build.sh` uploads the APK with `custom_id=trvis-kritansh` (skipped when `BROWSERSTACK_APP` is already set), builds `TRViS.UITests` with `MSBuildEnableWorkloadResolver=false`, runs the whole suite with plain `dotnet test` against `https://hub-cloud.browserstack.com/wd/hub` and prints the build URL. It never prints the keys. `--dry-run` only checks the environment.

What it sets: `BS_PROJECT_NAME=trvis-kritansh`, `BS_BUILD_NAME` and `BROWSERSTACK_BUILD_NAME` = `trvis-kritansh nightly`, `BS_DEVICE="Samsung Galaxy Tab A9 Plus"`, `BS_OS_VERSION=14.0`, `UITEST_PLATFORM=android`, and the `platform`, `appPath` and `appiumUrl` run parameters. Plain `dotnet test` builds `bstack:options` from these variables; `browserstack.yml` only feeds Test Reporting.

- One run takes about 30 minutes; fixtures run one after another. Don't start two `dotnet test` runs on one machine (the BrowserStack adapter shares a temp folder).
- Results: `TRViS.UITests/TestResults/full.trx`.
- `USE_RENDER_SERVER=1` points `TRVIS_REFERENCE_SERVER` at the Render server below, which removes environment fault E1 (23 failures expected instead of 24).

## Render

| | |
| --- | --- |
| Service | `trvis-kritansh-server` (`srv-dcgh196gekts73evngmg`), free plan, Singapore, Docker, health check `/health` |
| URL | `https://trvis-kritansh-server.onrender.com` (WebSocket: `wss://trvis-kritansh-server.onrender.com`) |
| Code | [kritansh20/trvis-testbed-server](https://github.com/kritansh20/trvis-testbed-server) `main`, auto-deploy, same settings as `trvis-testbed-server` |
| Env | `TRVIS_DIAGRAM_NAME=TRViS Testbed Diagram`, `TRVIS_CONTROL_TOKEN` (generated secret, read it from the dashboard) |

Ajay's suite does not need a server: his environment faults point at `http://localhost:8080/` and `https://timetable-api.staging.trvis.test/` on purpose, and his suite has no `LiveServerTests`. The server is there for fixing E1 (`TRVIS_REFERENCE_SERVER`) and for live checks. The free service sleeps after 15 minutes idle; the first request can take about a minute.

## Expected failures (24, from Ajay's `trvis-nightly #1`, not yet verified here)

These come from Ajay's build and the analysis of his session `1797264151694`. Mark them verified once our own run reproduces them.

### Test bugs (12)

| Seeding commit | Mistake | Failing tests |
| --- | --- | --- |
| `59be7e5` | `TestSeedSampleFilesButton` renamed to `StartHome.TestSeedSampleFixturesButton`, an id the app doesn't have | SelectFileDialogTests.TapUpFolder_ReturnsToRoot, SelectFileDialogTests.TapFolder_DrillsIntoSubFolder_ShowsBreadcrumbAndUpCard, SelectFileDialogTests.OpenDialog_WithSeededFixtures_ShowsFolderAndFileAtRoot |
| `59be7e5` | `Notification.Banner` renamed to `Notification.Banner.Root` | NotificationBannerTests.CompactBanner_Shows_WithAcknowledge, NotificationBannerTests.CompactBanner_TapExpandsToPopup, NotificationBannerTests.Banner_Cleared_WhenNextTrainButtonSwitchesTrain |
| `4d6408b` | `ThirdParty.ModalCloseButton` renamed to `ThirdParty.CloseButton` | NavigationTests.Footer_OpenAndCloseThirdPartyLicenses |
| `c8e0917` | First file-load dismissal wait cut to 1 s | SelectFileDialogTests.BrowseButton_FollowsFilePickerOverride_LoadsAndDismisses (Ajay calls it flaky) |
| `fe4441b` | `SimulateWebSocketDisconnectForTesting` taps the Connected seam | WebSocketReconnectTests.WebSocketDisconnect_ShowsServerNotConnectedTitleAndReconnectButton, WebSocketReconnectTests.ReconnectTap_WithoutStoredTarget_KeepsDisconnectedStateAndDoesNotCrash |
| `83f9b54` | After a failure the fixture relaunches the app instead of skipping, without resetting state such as the privacy flag | FirebaseSettingTests.PrivacyDialog_AcceptsAndDismissesReconfirmBanner, ServerIconTests.ServerInfoWithIcon_ShowsIconInsteadOfGlyph |

### Product bugs (5)

| Seeding commit | File | Change | Failing test |
| --- | --- | --- | --- |
| `1197561` | `TRViS/ViewModels/EasterEggPageViewModel.cs` | Header colour override swaps red and blue | HeaderColorSyncTests.HeaderColorOverride_AppliesToBothSettingsAndDTAC |
| `ec88c9f` | `TRViS/RootPages/HomeGridView.xaml.cs` | Server icon hidden in dark mode | ServerIconTests.ServerInfoWithDarkIcon_SwapsIconOnThemeChange |
| `29849bc` | `TRViS/RootPages/NotificationPopupPage.xaml.cs` | Title falls back to "通告" when the notification has no id | NotificationPopupTests.Notification_NoId_ShowsPopup_AndCloseDismisses |
| `29849bc` | same file | Important badge needs an order number | NotificationPopupTests.Notification_Received_ShowsPopup_AndAcknowledgeDismisses (likely: the error is a 30 s timeout) |
| `92779cc` | same file | `ReceiverLabel.Text = entry.Sender` | NotificationPopupTests.Notification_WithOrderNumberSenderReceiverAndIcon_ShowsAllFields (likely: same timeout signature) |

### Environment faults (3, from `05c53ab`)

| # | Fault | Failing tests |
| --- | --- | --- |
| E1 | `TRVIS_REFERENCE_SERVER` unset, health check goes to `http://localhost:8080/health` | WebSocketStatusIndicatorTests.AppBar_WebSocketStatus_TransitionsThroughConnectedDisconnectedReconnecting |
| E2 | `TRVIS_TIMETABLE_API` unset, health check goes to `https://timetable-api.staging.trvis.test/health`, which doesn't resolve | TrainSearchTests.TrainSearch_SearchSelectConfirm_SwitchesWholeDutyAndHeader, TrainSearchTests.TrainSearch_LocalJsonLoader_SearchSelectConfirm |

### Uncertain (4)

HorizontalTimetableTests.HorizontalTimetableButton_Visible_NavigatesToHorizontalTimetablePage, DTACTimetableTests.DemoData_LoadOpenAndExerciseTimetable_HappyPath, DTACResponsiveTests.ResponsiveColumns_ModeMatchesRealWidth_AndFlagsStayConsistent, DTACTimetableTests.GpsLocation_DeeplinkReachesLocationService.

On the device the D-TAC timetable was blank. No seeded app commit touches D-TAC, so these are not product regressions. Ajay attributes failures like these to the tablet landscape layout (3) and to the `83f9b54` relaunch knock-on (about 7 in total); a blank D-TAC on re-entry in a reused session is also a known flake. Our own run decides which.

## Notes

- Ajay's `428e737` added `deviceOrientation: landscape` and `d04d445` removed it again, so `fbefe01` sets no orientation. The device is a tablet; layout failures come from its width, not a setting here.
- `browserstack.yml` still names Ajay's `app: bs://ec5b4c9e…`, which is in his account. Plain `dotnet test` ignores it (the run script passes `appPath`).
- 5 tests stay commented out on both branches (`c4a383f`): KnownHttpsDestination_SkipsUnknownDestinationConfirmation, SeededHistory_DialogTransitions_FullFlow, DtacToHome_DoesNotBlank_OnAndroid, HeaderColorOverride_ResetToDefault_RevertsBothToTheSameColor, CompactBanner_RemovedOnDelete.
