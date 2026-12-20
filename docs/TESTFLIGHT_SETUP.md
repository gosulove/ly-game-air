# TestFlight CI/CD Setup Guide (`ly-game-air`)

The workflow [ios-testflight.yml](../.github/workflows/ios-testflight.yml) builds, cloud-signs using Xcode Automatic Signing + App Store Connect API Key, exports an IPA, and uploads `ly-game-air` to Apple TestFlight automatically when you push a version tag (`v1.0.0`) or manually trigger **Actions -> iOS TestFlight Deploy -> Run workflow**.

## Required GitHub Repository Secrets (4 Total)

Go to **GitHub Repository -> Settings -> Secrets and variables -> Actions -> Secrets** and configure:

| Secret Name | How to Obtain |
|---|---|
| `APPLE_TEAM_ID` | Your 10-character Apple Developer Team ID (developer.apple.com -> Membership). |
| `ASC_ISSUER_ID` | App Store Connect -> Users and Access -> Integrations -> App Store Connect API -> Issuer ID (UUID). |
| `ASC_KEY_ID` | The Key ID of your App Store Connect API Key (recommended role: **Admin** for Cloud-managed distribution signing). |
| `ASC_KEY_P8` | Contents of your `AuthKey_<KEY_ID>.p8` file (both raw PEM text and base64-encoded `.p8` are supported automatically). |

## Optional Repository Variable

| Variable Name | Default |
|---|---|
| `IOS_BUNDLE_ID` | `com.leongyutrading.lygameair` (override if you registered a different Bundle ID in App Store Connect). |

## Triggering a TestFlight Build

Option A — Manual trigger in GitHub UI:
1. Open **Actions -> iOS TestFlight Deploy**.
2. Click **Run workflow**, optionally set `marketing_version` (e.g. `1.0.0`), and run.

Option B — Push a release tag:
```bash
git tag v1.0.0
git push origin v1.0.0
```
