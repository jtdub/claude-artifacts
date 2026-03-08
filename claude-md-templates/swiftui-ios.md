# CLAUDE.md — SwiftUI iOS App Template

## Project Overview

<!-- Brief description of what this app does -->

## Platform & Toolchain

- iOS 17+ (iPhone primary, iPad adaptive)
- Xcode 16+ / Swift 5.10+
- SwiftUI with `@Observable` (iOS 17 Observation framework)

## Build & Development

### Prerequisites

- Xcode 16+, macOS 15+
- Install SwiftLint: `brew install swiftlint`
<!-- Uncomment if using XcodeGen:
- Install XcodeGen: `brew install xcodegen`
-->

### Build Commands

```bash
# Open in Xcode
open <AppName>.xcodeproj

# Build from command line
xcodebuild build \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO

# Run tests
xcodebuild test \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO

# Lint
swiftlint lint --strict
```

<!-- If using XcodeGen:
### Project Generation

Edit `project.yml` for target/build setting changes, not the `.xcodeproj` directly.

```bash
xcodegen generate
```
-->

## Architecture

**Pattern**: SwiftUI + MVVM with `@Observable` ViewModels

### Layer Responsibilities

| Layer | Role | Location |
|-------|------|----------|
| **Views** | UI rendering, user interaction | `Views/` or `Features/*/Views/` |
| **ViewModels** | Business logic, state management | `ViewModels/` or `Features/*/ViewModels/` |
| **Models** | Data structures, persistence schemas | `Models/` |
| **Services** | System framework wrappers, networking, I/O | `Services/` |
| **Utilities** | Extensions, constants, formatters | `Utilities/` |

### MVVM Rules

- Views observe ViewModels via `@Observable` — no `@Published` / `ObservableObject` for new code
- ViewModels own business logic — Views contain only layout and interaction
- ViewModels receive Services via initializer injection (not singletons)
- Views never import service types directly — always go through a ViewModel
- One ViewModel per feature screen (not per model)

```swift
// Good — @Observable ViewModel with injected service
@Observable
final class GearListViewModel {
    private let repository: GearRepository
    var items: [GearItem] = []
    var errorMessage: String?

    init(repository: GearRepository) {
        self.repository = repository
    }

    func loadItems() async {
        do {
            items = try await repository.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// Good — View observes ViewModel
struct GearListView: View {
    @State private var viewModel: GearListViewModel

    init(repository: GearRepository) {
        _viewModel = State(initialValue: GearListViewModel(repository: repository))
    }

    var body: some View {
        List(viewModel.items) { item in
            GearRowView(item: item)
        }
        .task { await viewModel.loadItems() }
    }
}
```

## Project Structure

```
<AppName>/
├── App/                        # @main entry point, AppState/DI container
│   ├── <AppName>App.swift
│   ├── ContentView.swift
│   └── AppState.swift          # Optional: owns top-level services
├── Models/                     # Data models (SwiftData @Model or plain structs)
├── Features/                   # Feature modules (alternative to flat Views/)
│   ├── <Feature>/
│   │   ├── Views/
│   │   └── ViewModels/
│   └── ...
├── Views/                      # If not using Features/ structure
│   ├── <Feature>/
│   │   ├── <Feature>ListView.swift
│   │   ├── <Feature>DetailView.swift
│   │   ├── <Feature>FormView.swift
│   │   └── <Feature>RowView.swift
│   ├── Components/             # Shared/reusable UI components
│   └── Settings/
├── ViewModels/                 # If not using Features/ structure
├── Services/                   # System framework wrappers
│   ├── LocationService.swift
│   ├── NetworkService.swift
│   └── ...
├── Utilities/
│   ├── Constants.swift
│   └── Extensions.swift
├── Resources/
│   └── Assets.xcassets
└── Info.plist
```

### View File Naming Convention

For each feature entity, follow this pattern:
- `<Entity>ListView.swift` — List/collection view
- `<Entity>DetailView.swift` — Detail/read view
- `<Entity>FormView.swift` — Create/edit form
- `<Entity>RowView.swift` — Row component for lists

## Persistence

<!-- Choose one and delete the other -->

### Option A: SwiftData

```swift
@Model
final class GearItem {
    var name: String
    var weight: Double
    var category: String
    var isPacked: Bool

    init(name: String, weight: Double, category: String, isPacked: Bool = false) {
        self.name = name
        self.weight = weight
        self.category = category
        self.isPacked = isPacked
    }
}
```

- Use `@Model` classes in `Models/`
- Configure `ModelContainer` in the app entry point
- Use `@Query` in views for simple reads, ViewModel for complex logic
- For CloudKit sync, add CloudKit capability and use `.cloudKitContainerIdentifier()`

### Option B: GRDB.swift

Use GRDB when you need:
- Full SQL control for spatial/complex queries
- Reliable migration system
- WAL mode for concurrent read/write
- Offline-first with conflict resolution

```swift
struct GearItem: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var name: String
    var weight: Double
    var category: String
    var isPacked: Bool
}
```

- Define `Repository` protocols for each model
- Use `DatabaseManager` as the single database owner
- Run migrations on app startup

## Services

Services wrap system frameworks and external APIs. Rules:

- One service per system concern (`LocationService`, `CameraService`, `NetworkMonitor`)
- Services are classes (reference types) owned by `AppState` or passed via dependency injection
- Services expose async methods or `AsyncSequence` — no completion handlers
- Services handle their own error mapping to domain errors

```swift
// Good — service wrapping CoreLocation
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    func requestLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            manager.requestLocation()
        }
    }
}
```

## Error Handling

- Define typed error enums per feature or service domain
- Use `LocalizedError` for user-facing messages
- ViewModels catch errors and set an `errorMessage: String?` property
- Views display errors via `.alert` bound to the ViewModel's error state
- **Never** force-unwrap (`!`) or `try!` in production code
- Use `guard let` for early returns on optionals

```swift
enum DataError: Error, LocalizedError {
    case notFound(String)
    case saveFailed(underlying: Error)
    case networkUnavailable

    var errorDescription: String? {
        switch self {
        case .notFound(let id): return "Item \(id) not found"
        case .saveFailed(let err): return "Save failed: \(err.localizedDescription)"
        case .networkUnavailable: return "No network connection"
        }
    }
}
```

## Testing

- **Framework**: XCTest (or Swift Testing with `@Test` if Xcode 16+)
- Test files: `<AppName>Tests/` mirroring source structure
- Test categories:
  - `ModelTests/` — Model logic, computed properties, validation
  - `ViewModelTests/` — Business logic with mocked services
  - `ServiceTests/` — Service logic with mocked system frameworks
  - `RepositoryTests/` — Data access (if using repository pattern)
- **UI Tests**: `<AppName>UITests/` for critical user flows
- Mock services via protocols for ViewModel testing

```swift
// Protocol-based service for testability
protocol GearRepositoryProtocol {
    func fetchAll() async throws -> [GearItem]
    func save(_ item: GearItem) async throws
}

// Mock for tests
final class MockGearRepository: GearRepositoryProtocol {
    var items: [GearItem] = []
    var shouldThrow = false

    func fetchAll() async throws -> [GearItem] {
        if shouldThrow { throw DataError.notFound("test") }
        return items
    }

    func save(_ item: GearItem) async throws {
        items.append(item)
    }
}
```

Run tests:
```bash
xcodebuild test \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

## Linting

SwiftLint with `--strict` in CI. Key rules:
- Line length: 120 warning / 150 error
- File length: 500 warning / 1000 error
- Function body length: 50 warning / 100 error
- Type body length: 300 warning / 500 error
- `force_unwrapping` enabled — avoid force unwraps
- `trailing_comma` and `opening_brace` disabled
- `empty_count`, `first_where`, `last_where`, `toggle_bool` enabled
- Custom rule: no `print()` statements — use `os.Logger` instead

## Security

- **Never** hardcode API keys or secrets in source code
- Store sensitive data in Keychain, not UserDefaults
- Use `URLSession` with default TLS — never disable certificate validation
- Validate all external input (API responses, deep links, user input)
- Use App Transport Security (ATS) — never disable globally
- Request minimum necessary permissions (location, camera, etc.)
- Use `@AppStorage` only for non-sensitive preferences
- Clear sensitive data from memory when no longer needed

## Concurrency

- Use Swift Concurrency (`async/await`, `Task`, `Actor`) — not GCD for new code
- Use `@MainActor` on ViewModels (UI state updates must be on main thread)
- Use `.task { }` modifier in Views for async work tied to view lifecycle
- Use `TaskGroup` for parallel independent operations
- Handle cancellation — check `Task.isCancelled` in long operations

## Offline-First Considerations

If the app must work offline:
- Persist all critical data locally before syncing
- Use `NWPathMonitor` to detect connectivity changes
- Queue operations when offline, sync when connectivity returns
- Show sync status to the user (last synced timestamp)
- Handle merge conflicts gracefully

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
- CI must pass (lint + build + test) before merge
