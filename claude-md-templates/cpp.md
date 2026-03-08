# CLAUDE.md — C++ Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Toolchain

- C++17 minimum (prefer C++20 or C++23 where supported)
- Compiler: GCC 13+ / Clang 17+ / MSVC 19.37+ (specify minimum)
- Build system: CMake 3.25+
- Package manager: vcpkg, Conan, or FetchContent via CMake

## Dependencies

- Managed via `vcpkg.json` manifest, `conanfile.txt`, or CMake `FetchContent`
- Pin dependency versions explicitly
- Prefer header-only or well-maintained libraries
- Minimize dependencies — the C++ standard library is extensive

## Build System (CMake)

```cmake
cmake_minimum_required(VERSION 3.25)
project(myproject VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Treat warnings as errors in CI
if(CMAKE_BUILD_TYPE STREQUAL "Release" OR CI_BUILD)
    add_compile_options(-Werror)
endif()
```

Build commands:
```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

## Code Style & Linting

- **Formatter**: `clang-format` with a `.clang-format` config
- **Linter**: `clang-tidy` with a `.clang-tidy` config
- **Static analysis**: `cppcheck`, or compiler warnings at maximum level
- Run before every commit: `clang-format -i src/**/*.cpp src/**/*.hpp && clang-tidy src/**/*.cpp`

### Compiler Warnings

Enable and treat as errors:
```cmake
target_compile_options(${PROJECT_NAME} PRIVATE
    $<$<CXX_COMPILER_ID:GNU,Clang>:
        -Wall -Wextra -Wpedantic -Wshadow -Wconversion
        -Wsign-conversion -Wnull-dereference -Wformat=2
    >
    $<$<CXX_COMPILER_ID:MSVC>:
        /W4 /permissive-
    >
)
```

### Naming Conventions

- `snake_case` for functions, variables, namespaces, file names
- `PascalCase` for classes, structs, enums, type aliases
- `UPPER_SNAKE_CASE` for macros and constants (prefer `constexpr` over macros)
- `m_` prefix for member variables (or trailing underscore `member_`)
- Header files: `.hpp` for C++, `.h` for C-compatible headers

## Testing

- **Framework**: Google Test (`gtest`) + Google Mock (`gmock`), or Catch2
- **Run tests**: `ctest --test-dir build --output-on-failure`
- Test files: `tests/` directory, one test file per source module
- Name tests: `TEST(SuiteName, DescriptiveTestName)`
- Use `ASSERT_*` for fatal checks, `EXPECT_*` for non-fatal

```cpp
#include <gtest/gtest.h>
#include "config_parser.hpp"

TEST(ConfigParser, ParsesValidConfig) {
    auto config = parse_config(R"({"port": 8080})");
    ASSERT_TRUE(config.has_value());
    EXPECT_EQ(config->port, 8080);
}

TEST(ConfigParser, ReturnsErrorOnEmptyInput) {
    auto config = parse_config("");
    ASSERT_FALSE(config.has_value());
    EXPECT_EQ(config.error(), ParseError::EmptyInput);
}

TEST(ConfigParser, ReturnsErrorOnInvalidJson) {
    auto config = parse_config("{invalid}");
    ASSERT_FALSE(config.has_value());
}
```

## Project Structure

```
project/
├── CMakeLists.txt
├── src/
│   ├── main.cpp
│   ├── config_parser.cpp
│   └── config_parser.hpp
├── include/                  # Public headers (if library)
│   └── myproject/
│       └── public_api.hpp
├── tests/
│   ├── CMakeLists.txt
│   └── test_config_parser.cpp
├── third_party/              # Vendored or FetchContent deps
├── .clang-format
├── .clang-tidy
├── CLAUDE.md
└── README.md
```

## Error Handling

- Use `std::expected<T, E>` (C++23) or `std::optional<T>` for functions that may fail without exceptions
- Use exceptions for truly exceptional situations (out of memory, programming errors)
- **Never** throw exceptions across library boundaries without documentation
- **Never** catch `...` without rethrowing or logging — don't silently swallow
- Use RAII for resource management — never manual `new`/`delete`
- Prefer `noexcept` on move constructors, destructors, and swap functions

```cpp
// Good — std::expected for recoverable errors (C++23)
std::expected<Config, ParseError> parse_config(std::string_view input) {
    if (input.empty()) {
        return std::unexpected(ParseError::EmptyInput);
    }
    // ... parse logic
    return Config{.port = parsed_port};
}

// Good — optional for "might not exist" semantics
std::optional<User> find_user(std::string_view id) {
    auto it = users_.find(id);
    if (it == users_.end()) return std::nullopt;
    return it->second;
}

// Good — RAII with smart pointers
auto connection = std::make_unique<DatabaseConnection>(config);
// No need to manually close — destructor handles it
```

## Modern C++ Practices

- **Smart pointers**: `std::unique_ptr` by default, `std::shared_ptr` only when shared ownership is required
- **No raw `new`/`delete`**: Use `std::make_unique` and `std::make_shared`
- **No C-style casts**: Use `static_cast`, `dynamic_cast`, `reinterpret_cast`, or `std::bit_cast`
- **No C-style arrays**: Use `std::array`, `std::vector`, or `std::span`
- **Use `std::string_view`** for non-owning string parameters
- **Use `constexpr`** over macros for constants and compile-time computation
- **Use structured bindings**: `auto [key, value] = *map.begin();`
- **Use range-based for loops**: `for (const auto& item : collection)`
- **Use `auto`** judiciously — when the type is obvious from context
- **Prefer `enum class`** over plain `enum` for type safety

```cpp
// Good — modern resource management
class Server {
    std::unique_ptr<Database> db_;
    std::vector<std::unique_ptr<Connection>> connections_;

public:
    // Use string_view for non-owning params
    explicit Server(std::string_view config_path);

    // Rule of zero — compiler-generated special members are correct
    // because all members are RAII types
};

// Good — constexpr over macros
constexpr int kMaxRetries = 3;
constexpr auto kTimeout = std::chrono::seconds{30};

// Bad
#define MAX_RETRIES 3
```

## Memory Safety

- **Use RAII everywhere** — resources are managed by their owning object's lifetime
- **Use smart pointers** — `unique_ptr` for sole ownership, `shared_ptr` for shared
- **Use `std::span`** (C++20) for non-owning views of contiguous memory
- **Use AddressSanitizer** in CI: `-fsanitize=address`
- **Use UndefinedBehaviorSanitizer**: `-fsanitize=undefined`
- **Use ThreadSanitizer** for concurrent code: `-fsanitize=thread`
- Avoid `reinterpret_cast` unless absolutely necessary and documented
- Never return references/pointers to local variables

```cmake
# Enable sanitizers in Debug builds
target_compile_options(${PROJECT_NAME} PRIVATE
    $<$<CONFIG:Debug>:-fsanitize=address,undefined>
)
target_link_options(${PROJECT_NAME} PRIVATE
    $<$<CONFIG:Debug>:-fsanitize=address,undefined>
)
```

## Security

- **Never** use `gets()`, `sprintf()`, `strcpy()` — use safe alternatives (`std::string`, `std::format`, or bounded versions)
- **Never** use `system()` with user-controlled input — use `execvp()` with argument arrays
- **Always** validate array/buffer bounds before access
- Use `std::string` and `std::vector` instead of raw buffers
- Use `std::format` (C++20) or `fmt::format` instead of `printf` family
- Enable stack protection: `-fstack-protector-strong`
- Enable ASLR and PIE: `-fPIE -pie`
- Run `valgrind` or sanitizers to detect memory errors

## Concurrency

- Use `std::jthread` (C++20) over `std::thread` — automatic join on destruction
- Protect shared state with `std::mutex` and `std::lock_guard`/`std::scoped_lock`
- Use `std::atomic` for simple shared counters/flags
- Prefer `std::scoped_lock` over `std::lock_guard` for multiple mutexes (deadlock prevention)
- Use `std::condition_variable` for producer-consumer patterns
- Use ThreadSanitizer (`-fsanitize=thread`) in CI

```cpp
// Good — scoped_lock for automatic unlock
std::mutex mutex_;
std::vector<Task> tasks_;

void add_task(Task task) {
    std::scoped_lock lock(mutex_);
    tasks_.push_back(std::move(task));
}
```

## Documentation

- Use `///` or `/** */` Doxygen-style comments on all public APIs
- Document parameters (`@param`), return values (`@return`), and exceptions (`@throws`)
- Use `@brief` for one-line summaries
- Keep header files clean — document in headers, implement in source files

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
