# CLAUDE.md — C Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Toolchain

- C11 minimum (prefer C17 or C23 where supported)
- Compiler: GCC 13+ / Clang 17+ (specify minimum)
- Build system: CMake 3.25+ or Make
- No compiler extensions unless documented and necessary

## Dependencies

- Keep dependencies minimal — C standard library and POSIX cover most needs
- Vendor small dependencies or use CMake `FetchContent`
- Pin versions for reproducible builds
- Document every third-party dependency and its license

## Build System (CMake)

```cmake
cmake_minimum_required(VERSION 3.25)
project(myproject VERSION 1.0.0 LANGUAGES C)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
```

Build commands:
```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

### Alternative: Makefile

```makefile
CC       := gcc
CFLAGS   := -std=c17 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -O2
LDFLAGS  :=
SRC      := $(wildcard src/*.c)
OBJ      := $(SRC:.c=.o)
TARGET   := myprogram

$(TARGET): $(OBJ)
	$(CC) $(LDFLAGS) -o $@ $^

%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f $(OBJ) $(TARGET)
```

## Code Style & Linting

- **Formatter**: `clang-format` with a `.clang-format` config
- **Linter**: `clang-tidy`, `cppcheck`
- **Static analysis**: GCC/Clang warnings at maximum level + `scan-build` (Clang static analyzer)
- Run before every commit: `clang-format -i src/*.c src/*.h && cppcheck --enable=all src/`

### Compiler Warnings

Enable comprehensive warnings:
```cmake
target_compile_options(${PROJECT_NAME} PRIVATE
    -Wall -Wextra -Wpedantic -Wshadow -Wconversion
    -Wsign-conversion -Wnull-dereference -Wformat=2
    -Wstrict-prototypes -Wmissing-prototypes
    -Wdouble-promotion -Wwrite-strings
)
```

### Naming Conventions

- `snake_case` for functions, variables, file names
- `PascalCase` or `snake_case` for typedefs/structs (be consistent within project)
- `UPPER_SNAKE_CASE` for macros and constants
- Prefix public API functions with module name: `config_parse()`, `config_free()`
- Header files: `.h`, source files: `.c`

## Testing

- **Framework**: `Unity`, `Check`, `cmocka`, or `greatest` (header-only)
- **Run tests**: `ctest --test-dir build --output-on-failure`
- Test files: `tests/` directory, one test file per module
- Test naming: `test_<module>_<scenario>`
- Always test error paths and edge cases

```c
// Using Unity test framework
#include "unity.h"
#include "config_parser.h"

void setUp(void) {}
void tearDown(void) {}

void test_parse_valid_config(void) {
    config_t config;
    int result = config_parse("{\"port\": 8080}", &config);
    TEST_ASSERT_EQUAL_INT(0, result);
    TEST_ASSERT_EQUAL_INT(8080, config.port);
    config_free(&config);
}

void test_parse_empty_input_returns_error(void) {
    config_t config;
    int result = config_parse("", &config);
    TEST_ASSERT_EQUAL_INT(ERR_EMPTY_INPUT, result);
}

void test_parse_null_input_returns_error(void) {
    config_t config;
    int result = config_parse(NULL, &config);
    TEST_ASSERT_EQUAL_INT(ERR_NULL_INPUT, result);
}

int main(void) {
    UNITY_BEGIN();
    RUN_TEST(test_parse_valid_config);
    RUN_TEST(test_parse_empty_input_returns_error);
    RUN_TEST(test_parse_null_input_returns_error);
    return UNITY_END();
}
```

## Project Structure

```
project/
├── CMakeLists.txt (or Makefile)
├── src/
│   ├── main.c
│   ├── config_parser.c
│   └── config_parser.h
├── include/                  # Public headers (if library)
│   └── myproject/
│       └── public_api.h
├── tests/
│   ├── CMakeLists.txt
│   └── test_config_parser.c
├── .clang-format
├── CLAUDE.md
└── README.md
```

## Error Handling

C has no exceptions. Use consistent error handling conventions throughout the project.

### Convention 1: Return Error Codes

```c
// Define error codes in a header
typedef enum {
    ERR_OK = 0,
    ERR_NULL_INPUT,
    ERR_INVALID_FORMAT,
    ERR_OUT_OF_MEMORY,
    ERR_IO_FAILURE,
} error_t;

// Return error code, output via pointer parameter
error_t config_parse(const char *input, config_t *out_config) {
    if (input == NULL || out_config == NULL) {
        return ERR_NULL_INPUT;
    }
    if (strlen(input) == 0) {
        return ERR_INVALID_FORMAT;
    }
    // ... parse logic
    return ERR_OK;
}

// Caller checks the return value
error_t err = config_parse(input, &config);
if (err != ERR_OK) {
    fprintf(stderr, "Failed to parse config: %s\n", error_to_string(err));
    return EXIT_FAILURE;
}
```

### Convention 2: Return NULL on Failure + errno

```c
// For functions that return pointers
config_t *config_parse(const char *input) {
    if (input == NULL) {
        errno = EINVAL;
        return NULL;
    }
    config_t *config = malloc(sizeof(*config));
    if (config == NULL) {
        return NULL;  // errno set by malloc
    }
    // ... parse logic
    return config;
}
```

### Rules

- **Always** check return values — never ignore errors
- **Always** check `malloc` return values for NULL
- **Always** document which error codes a function can return
- Use `goto cleanup` pattern for resource cleanup on error
- Provide `error_to_string()` functions for error codes

### Goto Cleanup Pattern

```c
error_t process_file(const char *path) {
    error_t err = ERR_OK;
    FILE *file = NULL;
    char *buffer = NULL;

    file = fopen(path, "r");
    if (file == NULL) {
        err = ERR_IO_FAILURE;
        goto cleanup;
    }

    buffer = malloc(BUFFER_SIZE);
    if (buffer == NULL) {
        err = ERR_OUT_OF_MEMORY;
        goto cleanup;
    }

    // ... process file ...

cleanup:
    free(buffer);    // free(NULL) is safe
    if (file) fclose(file);
    return err;
}
```

## Memory Management

- **Every `malloc` must have a corresponding `free`** — document ownership
- **Always check `malloc` return values** for NULL
- Use `calloc` when zero-initialization is needed
- Use `sizeof(*ptr)` instead of `sizeof(Type)` for resilience to type changes
- Set pointers to NULL after freeing to catch use-after-free
- Use Valgrind and AddressSanitizer to detect leaks

```c
// Good — sizeof(*ptr) pattern
config_t *config = malloc(sizeof(*config));
if (config == NULL) {
    return ERR_OUT_OF_MEMORY;
}

// Good — document ownership transfer
// Caller takes ownership, must call config_free()
config_t *config_parse(const char *input);
void config_free(config_t *config);
```

### Sanitizers

Enable in debug builds:
```cmake
target_compile_options(${PROJECT_NAME} PRIVATE
    $<$<CONFIG:Debug>:-fsanitize=address,undefined -fno-omit-frame-pointer>
)
target_link_options(${PROJECT_NAME} PRIVATE
    $<$<CONFIG:Debug>:-fsanitize=address,undefined>
)
```

```bash
# Valgrind for memory leak detection
valgrind --leak-check=full --show-leak-kinds=all ./build/myprogram

# Valgrind for uninitialized memory
valgrind --track-origins=yes ./build/myprogram
```

## Security

- **Never** use `gets()` — use `fgets()` with explicit buffer size
- **Never** use `sprintf()` — use `snprintf()` with buffer size
- **Never** use `strcpy()`/`strcat()` — use `strncpy()`/`strncat()` or `snprintf()`
- **Never** use `system()` with user-controlled input
- **Always** validate buffer sizes before writing
- **Always** validate array indices before access
- **Always** null-terminate strings explicitly after bounded copies
- Use `memset_s()` or volatile writes to clear sensitive data (passwords, keys)
- Enable stack protection: `-fstack-protector-strong`
- Enable ASLR: compile with `-fPIE` and link with `-pie`

```c
// Bad — buffer overflow
char buf[64];
strcpy(buf, user_input);  // No bounds check

// Good — bounded copy
char buf[64];
snprintf(buf, sizeof(buf), "%s", user_input);

// Bad — format string vulnerability
printf(user_input);

// Good — always use format string
printf("%s", user_input);

// Good — clear sensitive data
void clear_password(char *password, size_t len) {
    volatile char *p = (volatile char *)password;
    while (len--) {
        *p++ = 0;
    }
}
```

## Preprocessor

- **Minimize macro usage** — prefer `const`, `enum`, `inline` functions, `_Static_assert`
- Use include guards in all headers (`#ifndef` / `#define` / `#endif` or `#pragma once`)
- Use `_Static_assert` (C11) for compile-time checks
- Parenthesize all macro arguments: `#define MAX(a, b) ((a) > (b) ? (a) : (b))`
- Prefer `static inline` functions over function-like macros

```c
// Good — include guard
#ifndef MYPROJECT_CONFIG_PARSER_H
#define MYPROJECT_CONFIG_PARSER_H

// Good — compile-time check
_Static_assert(sizeof(int) >= 4, "int must be at least 32 bits");

// Good — inline function instead of macro
static inline int max_int(int a, int b) {
    return a > b ? a : b;
}

// Acceptable macro — when inline function cannot work (e.g., generic)
#define ARRAY_SIZE(arr) (sizeof(arr) / sizeof((arr)[0]))

#endif // MYPROJECT_CONFIG_PARSER_H
```

## Concurrency (if applicable)

- Use POSIX threads (`pthreads`) or C11 `<threads.h>`
- Protect shared state with mutexes — document which mutex protects which data
- Use `_Atomic` qualifier (C11) for simple shared variables
- Use ThreadSanitizer (`-fsanitize=thread`) in CI
- Avoid global mutable state — pass state explicitly

```c
#include <stdatomic.h>
#include <pthread.h>

// Good — atomic for simple counters
static atomic_int request_count = 0;

void handle_request(void) {
    atomic_fetch_add(&request_count, 1);
    // ...
}

// Good — mutex for complex shared state
static pthread_mutex_t cache_mutex = PTHREAD_MUTEX_INITIALIZER;
static cache_t cache;

error_t cache_get(const char *key, value_t *out) {
    pthread_mutex_lock(&cache_mutex);
    error_t err = cache_lookup(&cache, key, out);
    pthread_mutex_unlock(&cache_mutex);
    return err;
}
```

## Documentation

- Use Doxygen-style comments (`/** */` or `///`) on all public functions
- Document parameters (`@param`), return values (`@return`), and side effects
- Document memory ownership (who allocates, who frees)
- Document thread safety (is it safe to call from multiple threads?)
- Keep header files as the primary documentation — they are the public API

```c
/**
 * Parse a JSON configuration string.
 *
 * @param input  JSON string to parse. Must not be NULL.
 * @param config Output parameter. Populated on success. Caller must
 *               call config_free() when done.
 * @return ERR_OK on success, ERR_NULL_INPUT if input is NULL,
 *         ERR_INVALID_FORMAT if input is not valid JSON.
 *
 * @note Thread-safe. Does not modify global state.
 */
error_t config_parse(const char *input, config_t *config);
```

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
