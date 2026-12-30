# BoulderLog

![Android preview](docs/preview.png)

Choose a grade from V0 to V17. Save a project to track work in progress or a send to record a completed boulder. Include a name, location, date, wall style, attempts and notes about the moves. Tap an entry to update it, mark completion or delete it. Filter by status and search by location, name or notes.

Trends shows climbing days, attempts, highest completed grade and the distribution of sends by wall style. Each problem earns coins the first time it is marked completed. Badge options include Summit. Tools add the send percentage, a clipboard export of the current selection and a breakdown by grade.

## Local development

Run `flutter pub get`, `dart analyze` and `flutter test` from this project. Use `flutter run` with an Android device. The English UI runs independently of the network and stores data in a local Hive box. Deleting app storage or uninstalling erases it. No account, private server, analytics or advertising is required.

## Shop

Earn 2 coins per eligible action, up to 40 rewards per day, plus a daily gift of 10. Double rewards applies to earned coins and gifts. Purchased items apply immediately. Use the same control to disable an item and apply it again for free. Reset appearance restores default colors, background and skin. Tool toggles are independent.

The ten coin packs and one permanent skin in `iap_config/iap_products.json` require Play configuration. The local `iap_config/N333.json` is a disabled deployment template. The BoulderLog endpoint https://api2.blwsmartware.net/N333.json controls billing access. Failures and disabled billing leave local features available. See [RELEASE.md](RELEASE.md) for endpoint replacement, signing, client-side purchase limitations and Play testing.

Launcher artwork and store icon are available in `assets/logo.png` and `docs/play-icon.png`. Original generation prompts are in `docs/artwork.txt`. Keep the upload keystore and key properties outside source distribution.

