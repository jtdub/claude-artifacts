# CLAUDE.md — Swift Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Toolchain

- Swift 5.10+ / Swift 6.0+ (specify minimum version)
- Xcode 16+ or Swift Package Manager (SPM) for non-Apple platforms
- Target platforms: <!-- iOS 17+, macOS 14+, Linux, etc. -->

## Dependencies

- Managed via Swift Package Manager (`Package.swift`)
- Pin dependency versions with exact or range constraints
- Prefer Apple/first-party frameworks over third-party when functionality overlaps
- Audit new dependencies: check maintenance status, Swift version support, and license

## Code Style & Linting

- **Formatter**: `swift-format` (Apple's official formatter)
- **Linter**: `SwiftLint` with a `.swiftlint.yml` config
- Run before every commit: `swift-format format --in-place --recursive . && swiftlint`
- Zero warnings in CI — treat warnings as errors (`SWIFT_TREAT_WARNINGS_AS_ERRORS = YES`)

### Naming Conventions

- `camelCase` for functions, methods, variables, properties
- `PascalCase` for types, protocols, enums, associated types
- `camelCase` for enum cases (Swift convention)
- Boolean properties: use `is`, `has`, `should` prefix (`isEnabled`, `hasPermission`)
- Protocol names: use nouns for capabilities (`Collection`, `Codable`) or `-able`/`-ible` suffixes

## Testing

- **Framework**: `XCTest` or `Swift Testing` (Swift 6.0+)
- **Run tests**: `swift test` (SPM) or `xcodebuild test`
- Test files: `Tests/` directory mirroring source structure
- Name tests: `test_<function>_<scenario>_<expected>` or descriptive `@Test` names with Swift Testing
- Use `XCTAssertEqual`, `XCTAssertThrowsError`, etc. — not generic `XCTAssert`
- Mock protocols for dependency injection, not concrete types

### Swift Testing (6.0+)

```swift
import Testing

@Suite("UserService Tests")
struct UserServiceTests {
    @Test("authenticates valid credentials")
    func authenticateValidCredentials() async throws {
        let service = UserService(repository: MockUserRepository())
        let token = try await service.authenticate(email: "test@example.com", password: "secure123")
        #expect(token.isValid)
    }

    @Test("rejects invalid password")
    func rejectInvalidPassword() async throws {
        let service = UserService(repository: MockUserRepository())
        await #expect(throws: AuthError.invalidCredentials) {
            try await service.authenticate(email: "test@example.com", password: "wrong")
        }
    }
}
```

## Project Structure

### Swift Package Manager

```
project/
├── Package.swift
├── Sources/
│   └── PackageName/
│       ├── Models/
│       ├── Services/
│       ├── Utilities/
│       └── main.swift (if executable)
├── Tests/
│   └── PackageNameTests/
│       ├── Models/
│       └── Services/
├── CLAUDE.md
└── README.md
```

### Xcode / iOS / macOS App

```
project/
├── App/
│   ├── AppDelegate.swift or App.swift (SwiftUI)
│   ├── Views/
│   ├── ViewModels/
│   ├── Models/
│   ├── Services/
│   ├── Resources/
│   └── Info.plist
├── Tests/
├── UITests/
├── CLAUDE.md
└── README.md
```

## Error Handling

- Use `throws` / `async throws` for operations that can fail
- Define typed errors with enums conforming to `Error` and `LocalizedError`
- **Never** force-unwrap (`!`) unless the invariant is provably safe and documented
- **Never** use `try!` or `as!` in production code
- Use `guard let` for early returns on optionals — avoid deep nesting
- Provide meaningful error descriptions via `LocalizedError`

```swift
enum NetworkError: Error, LocalizedError {
    case invalidURL(String)
    case unauthorized
    case serverError(statusCode: Int)
    case decodingFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid URL: \(url)"
        case .unauthorized:
            return "Authentication required"
        case .serverError(let code):
            return "Server error (HTTP \(code))"
        case .decodingFailed(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        }
    }
}
```

## Optionals

- Prefer `guard let` over `if let` for early exits
- Use `??` (nil coalescing) for defaults
- Use optional chaining (`object?.property?.method()`) for safe access
- **Never** force-unwrap without a comment explaining why it's safe
- Use `compactMap` to filter nil values from collections

```swift
// Good — guard for early exit
guard let user = repository.findUser(id: userId) else {
    throw UserError.notFound(userId)
}

// Good — nil coalescing for defaults
let displayName = user.nickname ?? user.email

// Bad — force unwrap
let user = repository.findUser(id: userId)!
```

## Concurrency

- Use Swift Concurrency (`async/await`, `Task`, `Actor`) — not completion handlers for new code
- Use `@MainActor` for UI updates
- Use `actor` for thread-safe mutable state
- Avoid `DispatchQueue` in new code — prefer structured concurrency
- Use `TaskGroup` for parallel operations
- Handle cancellation with `Task.checkCancellation()` or `Task.isCancelled`

```swift
// Good — actor for thread-safe state
actor UserCache {
    private var cache: [String: User] = [:]

    func get(_ id: String) -> User? {
        cache[id]
    }

    func set(_ user: User) {
        cache[user.id] = user
    }
}

// Good — structured concurrency
func fetchDashboard() async throws -> Dashboard {
    async let profile = fetchProfile()
    async let orders = fetchOrders()
    async let notifications = fetchNotifications()
    return try await Dashboard(
        profile: profile,
        orders: orders,
        notifications: notifications
    )
}
```

## Security

- **Never** hardcode secrets, API keys, or tokens in source code
- Use Keychain for storing sensitive data on Apple platforms
- Use `URLSession` with TLS — never disable certificate validation
- Validate all external input (API responses, deep links, user input)
- Use `Codable` with explicit `CodingKeys` — don't trust server field names blindly
- Sanitize user input before displaying in UI (prevent injection in `WKWebView`)
- Use `Data.init(contentsOf:)` with caution on untrusted URLs
- Pin certificates for sensitive connections (certificate pinning)

## Memory Management

- Understand ARC (Automatic Reference Counting)
- Use `weak` references for delegates and parent references to avoid retain cycles
- Use `[weak self]` in closures that outlive the current scope
- Use `unowned` only when the referenced object is guaranteed to outlive the closure
- Use Instruments to detect memory leaks and retain cycles

```swift
// Good — weak self in closure
networkClient.fetch(url) { [weak self] result in
    guard let self else { return }
    self.handleResult(result)
}

// Good — weak delegate
protocol ViewModelDelegate: AnyObject { ... }

class ViewModel {
    weak var delegate: ViewModelDelegate?
}
```

## Documentation

- Use `///` doc comments on all public types, methods, and properties
- Include parameter descriptions, return values, and thrown errors
- Use code examples in documentation where helpful
- Run `swift package generate-documentation` to verify docs build

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
