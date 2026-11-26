# Repository Guidelines

## Project Structure

- `IconChanger/` contains the macOS SwiftUI app. Put app lifecycle code in `App/`, UI in `Views/`, and icon, setup, and background behavior in `Services/`. Configuration and archive handling live in `Config/`.
- `IconChangerCLI/IconChangerCLI.swift` is the command-line entry point. App images, localized strings, and bundled helpers live in `IconChanger/Resources/`.
- `tests/` contains standalone regression checks and `tests/fixtures/` holds test inputs. `scripts/` contains build and release tooling; `.github/workflows/` defines CI. User guides live in `docs/`, with translation sources in `translations/`.

## Build and Run

Use macOS with Xcode and Python 3. The app targets macOS 13.0 and later.

- `open IconChanger.xcodeproj` — select the `IconChanger` scheme and press **⌘R** to build and run locally.
- `xcodebuild build -project IconChanger.xcodeproj -scheme IconChanger -configuration Release -destination 'generic/platform=macOS' -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO` — run the same unsigned Release build as CI, using the pinned Swift packages.
- `bash scripts/build-ui-review.sh` — build a separate, ad-hoc-signed Debug app for visual review.

## Coding Style

Use four-space indentation in Swift, `UpperCamelCase` for types, and `lowerCamelCase` for methods and properties. Follow existing file names such as `BackgroundSchedulePolicy.swift` and `DisplaySettingsView.swift`. Keep testable policy logic out of SwiftUI views and use `IconChanger/Resources/Localizable.xcstrings` for localized UI text.

## Testing

Before running the tests locally, set up the Python dependency in a virtual environment:

```sh
python3 -m venv build/test-venv
source build/test-venv/bin/activate
python3 -m pip install --require-hashes -r scripts/requirements.txt
```

Run `bash tests/run.sh` before submitting. The suite runs shell and Python checks and compiles standalone Swift tests with `swiftc`; CI does not enforce a coverage threshold. Name new checks after the behavior in kebab case, mirroring `tests/background-schedule.sh` and `tests/background-schedule.swift`, and register them in `tests/run.sh`. Run the matching shell script directly during development.

## Commits and Pull Requests

Use short, imperative subjects with the prefixes seen in history, such as `fix:`, `docs:`, or `chore:`. In pull requests, explain the user-visible impact, link relevant issues, and list the checks you ran. Include screenshots for UI changes and note any localization or permission behavior you verified manually.
