# TestFlight CI/CD Setup Guide (`ly-game-air`)

The workflow [ios-testflight.yml](../.github/workflows/ios-testflight.yml) builds, signs, exports, and uploads `ly-game-air` to Apple TestFlight automatically when you push a version tag (`v1.0.0`) or manually trigger **Actions -> iOS TestFlight Deploy -> Run workflow**.

## Required GitHub Repository Secrets

Go to **GitHub Repository -> Settings -> Secrets and variables -> Actions -> Secrets** and add:

| Secret Name | How to Obtain |
|---|---|
| `APPLE_TEAM_ID` | Your 10-character Apple Developer Team ID (from developer.apple.com -> Membership). |
| `BUILD_CERTIFICATE_BASE64` | Export your **Apple Distribution** certificate (`.p12`) from Keychain Access, then run `base64 -i dist.p12 \| pbcopy`. |
| `P12_PASSWORD` | The password you set when exporting `dist.p12`. |
| `PROVISIONING_PROFILE_BASE64` | Download an **App Store** Distribution Provisioning Profile for your Bundle ID (`com.gosulove.lygameair`), then run `base64 -i profile.mobileprovision \| pbcopy`. |
| `KEYCHAIN_PASSWORD` | Any random strong string used for the temporary CI runner keychain. |
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect -> Users and Access -> Integrations -> App Store Connect API -> Create key with **App Manager** role -> copy Key ID. |
| `APP_STORE_CONNECT_ISSUER_ID` | Copy the Issuer ID shown at the top of the App Store Connect API page. |
| `APP_STORE_CONNECT_API_PRIVATE_KEY` | Paste the full contents of the downloaded `AuthKey_<KEY_ID>.p8` file (including `-----BEGIN PRIVATE KEY-----` lines). |

## Optional Repository Variable

| Variable Name | Default |
|---|---|
| `IOS_BUNDLE_ID` | `com.gosulove.lygameair` (override if you register a different Bundle ID in App Store Connect). |

## Triggering a TestFlight Build

Option A — Push a release tag:
```bash
git tag v1.0.0
git push origin v1.0.0
```

Option B — Manual trigger in GitHub UI:
1. Open **Actions -> iOS TestFlight Deploy**.
2. Click **Run workflow**, optionally set `marketing_version` (e.g. `1.0.1`), and run.
3. Within ~10 minutes, the build appears in App Store Connect -> TestFlight ready for your iPhone 17 & iPad!
