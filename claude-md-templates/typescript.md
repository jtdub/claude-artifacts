# CLAUDE.md — TypeScript Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Runtime

- TypeScript 5.x with `strict: true` in `tsconfig.json`
- Node.js 20+ (or Bun/Deno — specify if applicable)
- Target: ES2022 or later

## Dependencies

- **Package manager**: pnpm (preferred) or npm — be consistent, never mix
- Lock file (`pnpm-lock.yaml` or `package-lock.json`) must be committed
- Audit dependencies before adding: check size, maintenance status, and license
- Prefer well-maintained packages with TypeScript types included

## TypeScript Configuration

Required `tsconfig.json` settings:

```json
{
  "compilerOptions": {
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noImplicitOverride": true,
    "forceConsistentCasingInFileNames": true,
    "exactOptionalPropertyTypes": true,
    "noFallthroughCasesInSwitch": true
  }
}
```

- **Never** use `any` — use `unknown` and narrow types, or define proper types
- **Never** use `@ts-ignore` — use `@ts-expect-error` with an explanation if absolutely necessary
- **Never** use non-null assertions (`!`) unless the invariant is documented
- Prefer `interface` for object shapes, `type` for unions/intersections/utilities

## Code Style & Linting

- **Linter**: ESLint with `@typescript-eslint` recommended rules
- **Formatter**: Prettier (or Biome as a combined linter+formatter)
- Run before every commit: `eslint --fix . && prettier --write .`
- No lint warnings in CI

### Naming Conventions

- `camelCase` for variables, functions, methods
- `PascalCase` for classes, interfaces, types, enums, React components
- `UPPER_SNAKE_CASE` for constants
- Prefix interfaces with descriptive names, not `I` (e.g., `UserRepository`, not `IUserRepository`)

## Testing

- **Framework**: Vitest (preferred) or Jest
- **Run tests**: `vitest run` or `jest`
- Test files: colocated as `*.test.ts` or in `__tests__/` directory
- Name tests: `describe('<unit>')` → `it('should <expected behavior> when <condition>')`
- Use `vi.mock()` / `jest.mock()` sparingly — prefer dependency injection
- Minimum coverage target: 80% for new code

## Project Structure

```
project/
├── src/
│   ├── index.ts            # Entry point
│   ├── types/              # Shared type definitions
│   ├── utils/              # Pure utility functions
│   └── ...
├── tests/                  # Or colocated *.test.ts files
├── package.json
├── tsconfig.json
├── CLAUDE.md
└── README.md
```

## Error Handling

- Define custom error classes extending `Error` with a `code` property
- Use discriminated unions for Result types where appropriate
- Never swallow errors silently — log or rethrow with context
- Validate external data at system boundaries with Zod or similar

```typescript
// Good — typed errors with context
class AppError extends Error {
  constructor(
    message: string,
    public readonly code: string,
    public readonly cause?: Error,
  ) {
    super(message);
    this.name = "AppError";
  }
}

// Good — validate external input
const UserSchema = z.object({
  id: z.string().uuid(),
  email: z.string().email(),
  name: z.string().min(1).max(200),
});
type User = z.infer<typeof UserSchema>;
```

## Security

- **Never** use `eval()`, `Function()`, or `innerHTML` with untrusted data
- **Never** interpolate user input into SQL — use parameterized queries or an ORM
- **Always** validate and sanitize all external input (request bodies, query params, headers)
- **Always** encode output for the appropriate context (HTML, URL, JSON)
- **Never** hardcode secrets — use environment variables
- Use `crypto.randomUUID()` or `crypto.getRandomValues()` for tokens, not `Math.random()`
- Set security headers: CSP, X-Frame-Options, X-Content-Type-Options
- Use `zod`, `valibot`, or `ajv` for runtime input validation

```typescript
// Good — parameterized query
const user = await db.query("SELECT * FROM users WHERE id = $1", [userId]);

// Bad — SQL injection
const user = await db.query(`SELECT * FROM users WHERE id = '${userId}'`);
```

## Async Patterns

- Use `async/await` — never raw `.then()` chains
- Always handle promise rejections
- Use `Promise.all()` for independent concurrent operations
- Avoid floating promises — every promise must be awaited, returned, or explicitly voided

## Imports

- Use ES module imports (`import/export`), not CommonJS (`require`)
- Use path aliases (`@/` prefix) configured in `tsconfig.json`
- Barrel exports (`index.ts`) only for public API boundaries — not internal modules
- Order: external packages → internal aliases → relative imports

## Documentation

- JSDoc on exported functions and complex internal functions
- Document non-obvious parameters and return types
- Keep comments focused on "why", not "what"

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
