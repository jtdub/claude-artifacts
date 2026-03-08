# Architecture Patterns Guide

Practical guidance for making architectural decisions. Every section includes trade-offs and decision criteria.

---

## Table of Contents

1. [Monolith vs Microservices](#monolith-vs-microservices)
2. [API Design](#api-design)
3. [Error Handling Strategies](#error-handling-strategies)
4. [State Management](#state-management)
5. [Caching Patterns](#caching-patterns)
6. [Database Selection Guidance](#database-selection-guidance)
7. [Event-Driven vs Request-Response](#event-driven-vs-request-response)
8. [12-Factor App Principles](#12-factor-app-principles)

---

## Monolith vs Microservices

### Start with a Monolith

For most teams and projects, start with a well-structured monolith. Microservices solve organizational scaling problems, not technical ones.

### When a Monolith is the Right Choice

- Team is fewer than 20 engineers.
- You are building a new product and the domain is not well understood.
- You need to move fast and iterate on the design.
- You do not have the infrastructure expertise for distributed systems (service mesh, distributed tracing, container orchestration).

### When Microservices Make Sense

- Multiple teams need to deploy independently on different schedules.
- Parts of the system have vastly different scaling requirements (e.g., image processing vs. user authentication).
- You need technology heterogeneity (one service in Python for ML, another in Go for performance).
- The domain boundaries are well understood and stable.

### The Modular Monolith: Best of Both Worlds

Structure your monolith with clear module boundaries so it can be split later if needed:

```
myapp/
  modules/
    users/
      api.py          # HTTP handlers
      service.py      # Business logic
      repository.py   # Data access
      models.py       # Domain models
      __init__.py     # Public API for other modules
    billing/
      api.py
      service.py
      repository.py
      models.py
      __init__.py
    notifications/
      ...
```

**Rules for modular monoliths:**
- Modules communicate only through their public interfaces (`__init__.py` exports).
- No direct database table access across modules. If billing needs user data, it calls `users.get_user(id)`.
- Each module owns its database tables. No shared-table writes.
- Use a linter or architecture test to enforce boundaries:

```python
# Architecture test (using import-linter)
# setup.cfg
[importlinter]
root_package = myapp

[importlinter:contract:module-boundaries]
name = Module boundaries
type = independence
modules =
    myapp.modules.users
    myapp.modules.billing
    myapp.modules.notifications
```

### Microservices Cost Checklist

Before splitting into microservices, confirm you can handle:

- [ ] Service discovery and load balancing
- [ ] Distributed tracing (Jaeger, Zipkin, OpenTelemetry)
- [ ] Centralized logging (ELK, Loki, Datadog)
- [ ] Container orchestration (Kubernetes, ECS)
- [ ] CI/CD per service
- [ ] API versioning and backward compatibility
- [ ] Distributed transactions or eventual consistency
- [ ] Network partitions and partial failures
- [ ] Data consistency across services
- [ ] Development environment that runs all services locally

---

## API Design

### REST

The most common choice. Works well for CRUD-oriented domains.

**URL structure:**

```
GET    /api/v1/users              # List users
POST   /api/v1/users              # Create user
GET    /api/v1/users/{id}         # Get user
PUT    /api/v1/users/{id}         # Replace user
PATCH  /api/v1/users/{id}         # Partial update
DELETE /api/v1/users/{id}         # Delete user
GET    /api/v1/users/{id}/orders  # List user's orders
```

**Best practices:**
- Use nouns for resources, not verbs (`/users` not `/getUsers`).
- Use plural nouns (`/users` not `/user`).
- Use HTTP methods for actions (GET reads, POST creates, PUT replaces, PATCH updates, DELETE removes).
- Use HTTP status codes correctly:

| Code | Meaning              | Use When                                  |
|------|----------------------|-------------------------------------------|
| 200  | OK                   | Successful GET, PUT, PATCH                |
| 201  | Created              | Successful POST that creates a resource   |
| 204  | No Content           | Successful DELETE                         |
| 400  | Bad Request          | Invalid input from client                 |
| 401  | Unauthorized         | Missing or invalid authentication         |
| 403  | Forbidden            | Authenticated but not authorized          |
| 404  | Not Found            | Resource does not exist                   |
| 409  | Conflict             | Duplicate resource, state conflict        |
| 422  | Unprocessable Entity | Valid syntax but semantic error            |
| 429  | Too Many Requests    | Rate limit exceeded                       |
| 500  | Internal Server Error| Unexpected server failure                 |

**Pagination:**

```json
GET /api/v1/users?page=2&per_page=20

{
  "data": [...],
  "pagination": {
    "page": 2,
    "per_page": 20,
    "total": 143,
    "total_pages": 8
  }
}
```

For large datasets, use cursor-based pagination:

```json
GET /api/v1/events?after=cursor_abc123&limit=50

{
  "data": [...],
  "cursors": {
    "after": "cursor_xyz789",
    "has_more": true
  }
}
```

**Error response format -- be consistent:**

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid input",
    "details": [
      {"field": "email", "message": "Must be a valid email address"},
      {"field": "age", "message": "Must be at least 13"}
    ]
  }
}
```

### GraphQL

Choose GraphQL when clients have diverse data needs and you want to avoid over-fetching.

**Good fit:**
- Mobile apps with bandwidth constraints.
- Complex UIs that pull from many related entities.
- Rapid frontend iteration without backend changes.

**Poor fit:**
- Simple CRUD APIs.
- File uploads (use REST alongside).
- Real-time streaming (use subscriptions carefully, or prefer WebSockets/SSE).

**Schema-first design:**

```graphql
type User {
  id: ID!
  email: String!
  name: String!
  orders(first: Int, after: String): OrderConnection!
}

type Order {
  id: ID!
  total: Float!
  status: OrderStatus!
  items: [OrderItem!]!
}

enum OrderStatus {
  PENDING
  PAID
  SHIPPED
  DELIVERED
}

type Query {
  user(id: ID!): User
  users(first: Int, after: String): UserConnection!
}

type Mutation {
  createUser(input: CreateUserInput!): User!
  updateUser(id: ID!, input: UpdateUserInput!): User!
}
```

**Key practices:**
- Always implement query depth limiting and cost analysis to prevent abuse.
- Use DataLoader to batch and deduplicate database queries (the N+1 problem is severe in GraphQL).
- Version via schema evolution (add fields, deprecate old ones) instead of URL versioning.

### gRPC

Choose gRPC for internal service-to-service communication where performance matters.

**Good fit:**
- Microservice-to-microservice calls.
- Streaming data (bidirectional streaming).
- Polyglot environments (generate client/server code for any language from `.proto` files).

**Poor fit:**
- Browser clients (limited gRPC-Web support).
- Public APIs (REST is more accessible).
- Simple request-response where HTTP/JSON is sufficient.

```protobuf
syntax = "proto3";

service UserService {
  rpc GetUser(GetUserRequest) returns (User);
  rpc ListUsers(ListUsersRequest) returns (stream User);  // Server streaming
  rpc CreateUser(CreateUserRequest) returns (User);
}

message GetUserRequest {
  string id = 1;
}

message User {
  string id = 1;
  string email = 2;
  string name = 3;
}
```

### Decision Matrix

| Factor              | REST          | GraphQL       | gRPC          |
|---------------------|---------------|---------------|---------------|
| Learning curve      | Low           | Medium        | Medium        |
| Browser support     | Native        | Via libraries | Limited       |
| Performance         | Good          | Good          | Best          |
| Caching             | HTTP caching  | Complex       | Manual        |
| Type safety         | With OpenAPI  | Built-in      | Built-in      |
| Streaming           | SSE/WebSocket | Subscriptions | Native        |
| Best for            | Public APIs   | Flexible UIs  | Internal RPCs |

---

## Error Handling Strategies

### Principles

1. **Fail fast.** Detect errors early and stop processing. Do not let invalid state propagate.
2. **Be specific.** Catch specific exceptions, not broad categories.
3. **Add context.** Wrap errors with information about what was being attempted.
4. **Do not swallow errors.** If you catch an exception, either handle it properly or re-raise it.

### Layered Error Handling

```python
# Domain layer: Define specific error types
class OrderError(Exception):
    """Base class for order-related errors."""

class InsufficientStockError(OrderError):
    def __init__(self, product_id: str, requested: int, available: int):
        self.product_id = product_id
        self.requested = requested
        self.available = available
        super().__init__(
            f"Insufficient stock for {product_id}: "
            f"requested {requested}, available {available}"
        )

class PaymentDeclinedError(OrderError):
    def __init__(self, reason: str):
        self.reason = reason
        super().__init__(f"Payment declined: {reason}")

# Service layer: Raise domain errors
def place_order(user_id: str, items: list[OrderItem]) -> Order:
    for item in items:
        stock = inventory.get_stock(item.product_id)
        if stock < item.quantity:
            raise InsufficientStockError(item.product_id, item.quantity, stock)

    try:
        payment = payment_gateway.charge(user_id, total)
    except PaymentGatewayError as e:
        raise PaymentDeclinedError(str(e)) from e

    return order_repository.create(user_id, items, payment.id)

# API layer: Translate domain errors to HTTP responses
@app.errorhandler(InsufficientStockError)
def handle_insufficient_stock(e):
    return jsonify({
        "error": {
            "code": "INSUFFICIENT_STOCK",
            "message": str(e),
            "product_id": e.product_id,
            "available": e.available,
        }
    }), 409

@app.errorhandler(PaymentDeclinedError)
def handle_payment_declined(e):
    return jsonify({
        "error": {
            "code": "PAYMENT_DECLINED",
            "message": str(e),
        }
    }), 402
```

### Go Error Wrapping

```go
func GetUser(id string) (*User, error) {
    row := db.QueryRow("SELECT * FROM users WHERE id = $1", id)
    user := &User{}
    if err := row.Scan(&user.ID, &user.Email, &user.Name); err != nil {
        if errors.Is(err, sql.ErrNoRows) {
            return nil, fmt.Errorf("user %s not found: %w", id, ErrNotFound)
        }
        return nil, fmt.Errorf("querying user %s: %w", id, err)
    }
    return user, nil
}

// Caller can check the error type:
user, err := GetUser("abc")
if errors.Is(err, ErrNotFound) {
    // Return 404
}
```

### Retry with Backoff

For transient failures (network timeouts, 503 responses), retry with exponential backoff:

```python
import time
import random

def retry_with_backoff(func, max_retries=3, base_delay=1.0):
    for attempt in range(max_retries + 1):
        try:
            return func()
        except TransientError:
            if attempt == max_retries:
                raise
            delay = base_delay * (2 ** attempt) + random.uniform(0, 1)
            time.sleep(delay)
```

### Circuit Breaker

Prevent cascading failures when a dependency is down:

```python
class CircuitBreaker:
    def __init__(self, failure_threshold=5, recovery_timeout=30):
        self.failure_count = 0
        self.failure_threshold = failure_threshold
        self.recovery_timeout = recovery_timeout
        self.state = "closed"  # closed = normal, open = failing, half-open = testing
        self.last_failure_time = 0

    def call(self, func):
        if self.state == "open":
            if time.time() - self.last_failure_time > self.recovery_timeout:
                self.state = "half-open"
            else:
                raise CircuitOpenError("Circuit breaker is open")

        try:
            result = func()
            if self.state == "half-open":
                self.state = "closed"
                self.failure_count = 0
            return result
        except Exception:
            self.failure_count += 1
            self.last_failure_time = time.time()
            if self.failure_count >= self.failure_threshold:
                self.state = "open"
            raise
```

---

## State Management

### Server-Side State

**Stateless services are easier to scale.** Keep state in the database, cache, or external store.

```python
# BAD: In-memory state in a web server
active_sessions = {}  # Lost on restart, not shared across instances

@app.route("/login", methods=["POST"])
def login():
    active_sessions[user_id] = session_data

# GOOD: External state store
import redis

redis_client = redis.Redis()

@app.route("/login", methods=["POST"])
def login():
    redis_client.setex(
        f"session:{session_id}",
        timedelta(hours=1),
        json.dumps(session_data),
    )
```

### Client-Side State (Frontend)

**Principles:**
- **Server state** (data from APIs) and **UI state** (form values, open/closed) are different concerns. Treat them differently.
- Use a server-state library (React Query, SWR, Apollo Client) for API data. They handle caching, refetching, and staleness.
- Use local component state for UI concerns. Lift state up only when siblings need to share it.

```typescript
// Server state: use React Query
function UserProfile({ userId }: { userId: string }) {
  const { data, isLoading, error } = useQuery({
    queryKey: ["user", userId],
    queryFn: () => fetchUser(userId),
    staleTime: 5 * 60 * 1000, // 5 minutes
  });

  if (isLoading) return <Spinner />;
  if (error) return <ErrorMessage error={error} />;
  return <Profile user={data} />;
}

// UI state: local useState
function SearchBox() {
  const [query, setQuery] = useState("");
  const [isExpanded, setIsExpanded] = useState(false);
  // ...
}
```

### State Machine for Complex Workflows

When an entity has well-defined states and transitions, model it explicitly:

```python
from enum import Enum

class OrderState(Enum):
    DRAFT = "draft"
    SUBMITTED = "submitted"
    PAID = "paid"
    SHIPPED = "shipped"
    DELIVERED = "delivered"
    CANCELLED = "cancelled"

VALID_TRANSITIONS = {
    OrderState.DRAFT: {OrderState.SUBMITTED, OrderState.CANCELLED},
    OrderState.SUBMITTED: {OrderState.PAID, OrderState.CANCELLED},
    OrderState.PAID: {OrderState.SHIPPED, OrderState.CANCELLED},
    OrderState.SHIPPED: {OrderState.DELIVERED},
    OrderState.DELIVERED: set(),
    OrderState.CANCELLED: set(),
}

class Order:
    def transition_to(self, new_state: OrderState):
        if new_state not in VALID_TRANSITIONS[self.state]:
            raise InvalidTransitionError(
                f"Cannot transition from {self.state.value} to {new_state.value}"
            )
        self.state = new_state
        self.updated_at = datetime.now(timezone.utc)
```

---

## Caching Patterns

### Cache-Aside (Lazy Loading)

The application checks the cache first, and populates it on a miss.

```python
def get_user(user_id: str) -> User:
    # 1. Check cache
    cached = redis_client.get(f"user:{user_id}")
    if cached:
        return User.from_json(cached)

    # 2. Cache miss -- fetch from DB
    user = db.query(User).get(user_id)
    if user is None:
        raise NotFoundError(f"User {user_id} not found")

    # 3. Populate cache
    redis_client.setex(f"user:{user_id}", 300, user.to_json())  # TTL: 5 min
    return user
```

**Pros:** Only caches data that is actually requested. Simple to implement.
**Cons:** First request is always slow (cache miss). Stale data possible until TTL expires.

### Write-Through

Writes go to both the cache and the database simultaneously.

```python
def update_user(user_id: str, data: dict) -> User:
    user = db.query(User).get(user_id)
    user.update(data)
    db.commit()

    # Update cache immediately
    redis_client.setex(f"user:{user_id}", 300, user.to_json())
    return user
```

**Pros:** Cache is always up-to-date after writes.
**Cons:** Write latency increases. Cache may store data that is never read.

### Write-Behind (Write-Back)

Writes go to the cache first, and are asynchronously flushed to the database.

**Pros:** Lowest write latency. Can batch writes.
**Cons:** Risk of data loss if the cache crashes before flushing. Complex to implement correctly.

### Cache Invalidation

The two hardest problems in computer science: cache invalidation, naming things, and off-by-one errors.

**Strategies:**
- **TTL (Time-To-Live):** Simplest. Set an expiry. Accept that data may be stale for up to TTL seconds.
- **Event-driven invalidation:** When data changes, publish an event that invalidates the cache entry.
- **Versioned keys:** Include a version number in the cache key. Increment on change.

```python
# Event-driven invalidation
def update_user(user_id: str, data: dict) -> User:
    user = db.query(User).get(user_id)
    user.update(data)
    db.commit()

    # Invalidate instead of updating -- simpler and avoids race conditions
    redis_client.delete(f"user:{user_id}")
    return user
```

### What to Cache

| Data                        | Cache? | TTL        | Reason                             |
|-----------------------------|--------|------------|-------------------------------------|
| User profile                | Yes    | 5-15 min   | Read often, changes rarely          |
| Session data                | Yes    | Session TTL| Must be fast                        |
| Search results              | Maybe  | 1-5 min    | Depends on freshness requirements   |
| Dashboard aggregations      | Yes    | 1-5 min    | Expensive to compute                |
| Real-time stock prices      | No     | --         | Stale data is unacceptable          |
| Static configuration        | Yes    | 1 hour+    | Rarely changes                      |

---

## Database Selection Guidance

### Relational (PostgreSQL, MySQL)

**Choose when:**
- Data has well-defined relationships (users have orders, orders have items).
- You need ACID transactions.
- You need complex queries with JOINs.
- Your schema is relatively stable.

**PostgreSQL** is the default recommendation. It handles JSON, full-text search, geospatial data, and time-series data well enough that you often do not need a specialized database.

### Document (MongoDB, DynamoDB)

**Choose when:**
- Data is hierarchical or deeply nested.
- Schema varies significantly between records.
- You need horizontal scalability for very high write throughput.
- Access patterns are key-value or key-document (not complex joins).

**Do not choose because:**
- "We do not know our schema yet." (You still need to model your data.)
- "SQL is hard." (Learn SQL. It is worth it.)

### Key-Value (Redis, Memcached)

**Choose for:**
- Caching.
- Session storage.
- Rate limiting counters.
- Pub/sub messaging.
- Leaderboards and real-time counters.

### Time-Series (TimescaleDB, InfluxDB)

**Choose for:**
- Metrics, monitoring, observability data.
- IoT sensor data.
- Financial tick data.
- Any data that is append-mostly and queried by time range.

### Search (Elasticsearch, OpenSearch)

**Choose for:**
- Full-text search with relevance ranking.
- Log aggregation and analysis.
- Faceted search (filters + counts).

### Graph (Neo4j, Amazon Neptune)

**Choose for:**
- Social networks (friends-of-friends queries).
- Recommendation engines.
- Fraud detection (relationship patterns).
- Knowledge graphs.

### Decision Flowchart

```
Is your data relational with complex queries?
  YES -> PostgreSQL
  NO  -> Continue

Is it key-value access at massive scale?
  YES -> DynamoDB / Redis
  NO  -> Continue

Is it time-series data?
  YES -> TimescaleDB (if you already use Postgres) or InfluxDB
  NO  -> Continue

Do you need full-text search?
  YES -> Add Elasticsearch alongside your primary DB
  NO  -> Continue

Is it graph-shaped with deep traversals?
  YES -> Neo4j
  NO  -> PostgreSQL (it handles more than you think)
```

---

## Event-Driven vs Request-Response

### Request-Response (Synchronous)

The caller sends a request and waits for a response.

```
Client -> API Gateway -> Order Service -> Payment Service -> Response
                                                          <- Response
                                       <- Response
         <- Response
```

**Good for:**
- Operations where the client needs an immediate result.
- Simple CRUD operations.
- When the call chain is short (2-3 services).

**Drawbacks:**
- Tight coupling: caller must know about the callee.
- Cascading failures: if payment service is down, order service is blocked.
- Latency compounds with each hop.

### Event-Driven (Asynchronous)

Services communicate by publishing and consuming events.

```
Order Service -> publishes "OrderPlaced" event
                    |
                    +-> Payment Service (subscribes, processes payment)
                    +-> Inventory Service (subscribes, reserves stock)
                    +-> Notification Service (subscribes, sends email)
```

**Good for:**
- Decoupling services.
- Operations that do not need an immediate response.
- Fan-out: one event triggers multiple independent actions.
- Absorbing load spikes (queue acts as a buffer).

**Drawbacks:**
- Harder to debug (no single request trace).
- Eventual consistency (data is not immediately consistent across services).
- Message ordering and exactly-once delivery are hard problems.

### Event Design

```json
{
  "event_id": "evt_abc123",
  "event_type": "order.placed",
  "timestamp": "2026-03-07T15:30:00Z",
  "version": "1.0",
  "source": "order-service",
  "data": {
    "order_id": "ord_xyz789",
    "user_id": "usr_456",
    "total": 99.99,
    "items": [
      {"product_id": "prod_001", "quantity": 2, "price": 49.99}
    ]
  }
}
```

**Rules:**
- Include an event ID for idempotency (consumers can deduplicate).
- Include a version for schema evolution.
- Include enough data for consumers to act without calling back to the source.
- Use past tense for event names: `order.placed`, not `order.place`.

### Choosing a Message Broker

| Broker     | Best For                           | Ordering       | Persistence    |
|------------|------------------------------------|----------------|----------------|
| Kafka      | High-throughput event streaming    | Per-partition   | Long-term      |
| RabbitMQ   | Task queues, routing patterns      | Per-queue       | Configurable   |
| AWS SQS    | Simple cloud-native queuing        | Best-effort     | 14 days        |
| AWS SNS    | Fan-out pub/sub                    | No guarantee    | No (push-based)|
| Redis Streams | Lightweight streaming           | Per-stream      | Configurable   |
| NATS       | Low-latency microservice messaging | Per-subject     | With JetStream |

---

## 12-Factor App Principles

The [12-factor methodology](https://12factor.net) provides guidelines for building cloud-native applications. Here is a practical summary.

### I. Codebase

One codebase tracked in version control, many deploys.

- One repo per application. Not one repo per environment.
- Staging, production, and feature environments deploy from the same codebase.

### II. Dependencies

Explicitly declare and isolate dependencies.

```bash
# Python: requirements.txt or pyproject.toml with pinned versions
pip install -r requirements.txt

# Node: package.json + package-lock.json
npm ci

# Go: go.mod + go.sum
go mod verify

# Docker: explicit base image version
FROM python:3.12-slim  # Not python:latest
```

### III. Config

Store config in the environment, not in code.

```python
# GOOD: Read from environment
DATABASE_URL = os.environ["DATABASE_URL"]
REDIS_URL = os.environ.get("REDIS_URL", "redis://localhost:6379")
DEBUG = os.environ.get("DEBUG", "false").lower() == "true"

# BAD: Hardcoded config
DATABASE_URL = "postgres://prod-server:5432/mydb"
```

### IV. Backing Services

Treat backing services (databases, caches, email services) as attached resources.

- Connect via URLs from environment variables.
- Swapping a local PostgreSQL for an RDS instance should require only a config change, not a code change.

### V. Build, Release, Run

Strictly separate build, release, and run stages.

```
Build:   Code + Dependencies -> Build artifact (Docker image, binary)
Release: Build artifact + Config -> Release (tagged, immutable)
Run:     Execute the release
```

### VI. Processes

Execute the app as one or more stateless processes.

- No sticky sessions. Store session data in Redis or a database.
- No local filesystem for persistent data. Use object storage (S3).
- Any data that needs to persist between requests must go to a backing service.

### VII. Port Binding

Export services via port binding.

```python
# The app binds to a port and serves HTTP directly
# (not relying on a container injection like mod_wsgi)
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 8000)))
```

### VIII. Concurrency

Scale out via the process model.

- Scale by running more instances, not by making one instance bigger.
- Use a process manager (systemd, Kubernetes, Heroku dynos) to manage multiple processes.
- Different process types for different workloads: web processes, worker processes, scheduler processes.

### IX. Disposability

Maximize robustness with fast startup and graceful shutdown.

```python
import signal

def graceful_shutdown(signum, frame):
    """Handle SIGTERM: stop accepting new requests, finish in-flight ones."""
    server.stop_accepting()
    # Wait for in-flight requests to complete (with timeout)
    server.wait_for_completion(timeout=30)
    sys.exit(0)

signal.signal(signal.SIGTERM, graceful_shutdown)
```

### X. Dev/Prod Parity

Keep development, staging, and production as similar as possible.

- Use Docker Compose to run the same backing services locally.
- Do not use SQLite in dev and PostgreSQL in production.
- Deploy frequently to reduce the gap between dev and prod.

### XI. Logs

Treat logs as event streams.

```python
import logging
import sys

# Write to stdout, let the platform (Docker, K8s, Heroku) handle collection
logging.basicConfig(
    stream=sys.stdout,
    level=logging.INFO,
    format='{"timestamp":"%(asctime)s","level":"%(levelname)s","message":"%(message)s"}',
)
```

- Do not write to log files in the application. Write to stdout/stderr.
- Let the infrastructure route logs to a log aggregator (ELK, Loki, CloudWatch).

### XII. Admin Processes

Run admin/management tasks as one-off processes.

```bash
# Database migrations
python manage.py migrate

# One-off data fixes
python manage.py shell -c "fix_broken_orders()"

# These should run in the same environment as the app,
# using the same codebase and config.
```

---

## Quick Decision Guide

| Decision                      | Default Choice            | Reconsider When                          |
|-------------------------------|---------------------------|------------------------------------------|
| Architecture                  | Modular monolith          | Multiple teams, independent scaling      |
| API style                     | REST with OpenAPI         | Complex/nested data needs (GraphQL), internal RPC (gRPC) |
| Database                      | PostgreSQL                | Massive key-value scale, time-series, graph |
| Communication                 | Request-response          | Fan-out, decoupling, spike absorption    |
| Caching                       | Cache-aside with Redis    | Write-heavy with low-latency needs       |
| State                         | Stateless services + external store | Real-time collaboration, gaming  |
| Error handling                | Typed errors + middleware | Complex retry/circuit-breaker needs      |
