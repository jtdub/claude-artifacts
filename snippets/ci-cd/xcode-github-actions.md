# Xcode / iOS GitHub Actions Workflows

CI/CD workflow snippets for iOS/macOS apps built with Xcode.

## Basic iOS CI (Lint + Build + Test)

```yaml
name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  lint:
    name: SwiftLint
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4

      - name: Install SwiftLint
        run: brew install swiftlint

      - name: Lint
        run: swiftlint lint --strict --reporter github-actions-logging

  build-and-test:
    name: Build & Test
    runs-on: macos-15
    needs: lint
    steps:
      - uses: actions/checkout@v4

      - name: Select Xcode
        run: |
          XCODE_PATH=$(ls -d /Applications/Xcode*.app 2>/dev/null | sort -V | tail -1)
          echo "Using Xcode at: $XCODE_PATH"
          sudo xcode-select -s "$XCODE_PATH/Contents/Developer"
          xcodebuild -version

      - name: Find Simulator
        id: simulator
        run: |
          SIM_NAME=$(xcrun simctl list devices available -j | \
            python3 -c "
          import json, sys
          data = json.load(sys.stdin)
          for runtime, devices in data['devices'].items():
              if 'iOS' in runtime:
                  for d in devices:
                      if 'iPhone' in d['name'] and d['isAvailable']:
                          print(d['name']); sys.exit(0)
          ")
          echo "name=$SIM_NAME" >> "$GITHUB_OUTPUT"
          echo "Found simulator: $SIM_NAME"

      - name: Build
        run: |
          xcodebuild build \
            -project <AppName>.xcodeproj \
            -scheme <AppName> \
            -destination 'platform=iOS Simulator,name=${{ steps.simulator.outputs.name }}' \
            -quiet \
            CODE_SIGNING_ALLOWED=NO

      - name: Test
        timeout-minutes: 10
        run: |
          set -o pipefail
          xcodebuild test \
            -project <AppName>.xcodeproj \
            -scheme <AppName> \
            -destination 'platform=iOS Simulator,name=${{ steps.simulator.outputs.name }}' \
            -parallel-testing-enabled YES \
            CODE_SIGNING_ALLOWED=NO \
            2>&1 | tee /dev/stderr | tail -100
```

## With XcodeGen

If your project uses XcodeGen to generate the `.xcodeproj` from `project.yml`:

```yaml
      - name: Install XcodeGen
        run: brew install xcodegen

      - name: Generate Xcode Project
        run: xcodegen generate

      # Then Build and Test steps as above
```

## With Swift Package Manager Dependencies

```yaml
      - name: Resolve Packages
        run: |
          xcodebuild -resolvePackageDependencies \
            -project <AppName>.xcodeproj \
            -scheme <AppName>
```

## With Git Submodules

```yaml
      - uses: actions/checkout@v4
        with:
          submodules: recursive
```

## Simulator Boot & Discovery (Reusable)

For reliable simulator handling across macOS runner versions:

```yaml
      - name: Find and Boot Simulator
        id: simulator
        run: |
          # Find first available iPhone simulator
          SIM_INFO=$(xcrun simctl list devices available -j | \
            python3 -c "
          import json, sys
          data = json.load(sys.stdin)
          for runtime, devices in data['devices'].items():
              if 'iOS' in runtime:
                  for d in devices:
                      if 'iPhone' in d['name'] and d['isAvailable']:
                          print(d['name'])
                          print(d['udid'])
                          sys.exit(0)
          ")
          SIM_NAME=$(echo "$SIM_INFO" | head -1)
          SIM_UDID=$(echo "$SIM_INFO" | tail -1)

          if [ -z "$SIM_NAME" ]; then
            echo "No iPhone simulator found"
            echo "destination=generic/platform=iOS Simulator" >> "$GITHUB_OUTPUT"
          else
            echo "Found: $SIM_NAME ($SIM_UDID)"
            echo "destination=platform=iOS Simulator,id=$SIM_UDID" >> "$GITHUB_OUTPUT"
            # Pre-boot for faster test startup
            xcrun simctl boot "$SIM_UDID" 2>/dev/null || true
            xcrun simctl bootstatus "$SIM_UDID" -b 2>/dev/null || true
          fi
```

Then use `${{ steps.simulator.outputs.destination }}` in build/test steps.

## Multi-Platform (iOS + macOS)

```yaml
jobs:
  lint:
    name: SwiftLint
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - run: brew install swiftlint
      - run: swiftlint lint --strict --reporter github-actions-logging

  test-ios:
    name: Test (iOS)
    runs-on: macos-15
    needs: lint
    steps:
      - uses: actions/checkout@v4
        with:
          submodules: recursive

      - name: Select Xcode
        run: |
          sudo xcode-select -s "$(ls -d /Applications/Xcode*.app | sort -V | tail -1)/Contents/Developer"

      - name: Build & Test
        timeout-minutes: 15
        run: |
          set -o pipefail
          xcodebuild test \
            -project <AppName>.xcodeproj \
            -scheme <AppName> \
            -destination 'platform=iOS Simulator,name=iPhone 16' \
            -parallel-testing-enabled YES \
            CODE_SIGNING_ALLOWED=NO \
            EXCLUDED_ARCHS='x86_64' \
            2>&1 | tail -50

  test-macos:
    name: Test (macOS)
    runs-on: macos-15
    needs: lint
    steps:
      - uses: actions/checkout@v4
        with:
          submodules: recursive

      - name: Select Xcode
        run: |
          sudo xcode-select -s "$(ls -d /Applications/Xcode*.app | sort -V | tail -1)/Contents/Developer"

      - name: Build & Test
        timeout-minutes: 15
        run: |
          set -o pipefail
          xcodebuild test \
            -project <AppName>.xcodeproj \
            -scheme <AppName> \
            -destination 'platform=macOS' \
            -parallel-testing-enabled YES \
            CODE_SIGNING_ALLOWED=NO \
            2>&1 | tail -50
```

## UI Tests (Separate Job)

UI tests are slower — run them separately so unit tests provide fast feedback:

```yaml
  ui-tests:
    name: UI Tests
    runs-on: macos-15
    needs: build-and-test  # Only run after unit tests pass
    steps:
      - uses: actions/checkout@v4

      - name: Select Xcode
        run: |
          sudo xcode-select -s "$(ls -d /Applications/Xcode*.app | sort -V | tail -1)/Contents/Developer"

      - name: Run UI Tests
        timeout-minutes: 20
        run: |
          set -o pipefail
          xcodebuild test \
            -project <AppName>.xcodeproj \
            -scheme <AppName> \
            -destination 'platform=iOS Simulator,name=iPhone 16' \
            -only-testing:<AppName>UITests \
            CODE_SIGNING_ALLOWED=NO \
            2>&1 | tail -50
```

## Tips

- **Always use `CODE_SIGNING_ALLOWED=NO`** in CI — signing isn't needed for simulator builds
- **Use `EXCLUDED_ARCHS='x86_64'`** for iOS builds on Apple Silicon runners to avoid architecture issues
- **Set `timeout-minutes`** on test steps — hung tests shouldn't block CI forever
- **Use `concurrency` with `cancel-in-progress`** to avoid wasting runner time on superseded commits
- **Use `--reporter github-actions-logging`** for SwiftLint to get inline annotations on PRs
- **Cache Homebrew** if brew installs are slow:
  ```yaml
  - uses: actions/cache@v4
    with:
      path: /opt/homebrew
      key: brew-${{ runner.os }}-swiftlint
  ```
