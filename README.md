# Users API

A lightweight RESTful API built with Ruby on Rails for creating, listing and updating users.

The application uses SQLite for persistence, token-based authentication with separate read and write access levels, and Docker for a reproducible local development environment.

The focus of this implementation is on API design, authentication and authorisation, data integrity and automated testing, while keeping the architecture simple and appropriate for the scope of the exercise.

## Tech Stack

- Ruby 4.0.10
- Rails 8.1
- SQLite
- RSpec
- Docker and Docker Compose

## Getting Started

### Prerequisites

- Docker
- Docker Compose

No local Ruby, Rails or SQLite installation is required.

### Configuration

Clone the repository and navigate to the project directory.

Create a local environment file:

```bash
cp .env.example .env
```

Generate two distinct API tokens:

```bash
openssl rand -hex 32
openssl rand -hex 32
```

Add the generated tokens to `.env`:

```dotenv
API_READ_TOKEN=your_read_token
API_WRITE_TOKEN=your_write_token
```

The `.env` file is excluded from version control.

### Running the Application

```bash
docker compose up --build
```

The database is prepared automatically on startup.

The API is available at `http://localhost:3000`.

To verify that the application is running:

```bash
curl -i http://localhost:3000/up
```

To stop the application:

```bash
docker compose down
```

SQLite data is persisted in a named Docker volume and retained between container restarts.

## Authentication and Authorisation

The API uses bearer token authentication with two access levels:

| Token | GET /users | POST /users | PATCH /users/:id |
|---|---|---|---|
| Read token | Allowed | Forbidden | Forbidden |
| Write token | Allowed | Allowed | Allowed |

Tokens must be provided in the Authorization header:

```http
Authorization: Bearer <token>
```

Missing or invalid credentials return `401 Unauthorized`.
A valid token with insufficient permissions returns
`403 Forbidden`.

Tokens are configured through environment variables rather than being hardcoded into the application.

Token comparisons use `ActiveSupport::SecurityUtils.secure_compare` to mitigate timing attacks.

### Design Rationale

Static bearer tokens were chosen as a lightweight authentication mechanism appropriate for the scope of this exercise.

Separate read and write permissions demonstrate the distinction between authentication and authorisation while following the principle of least privilege.

Authentication is centralised in `ApplicationController`, while write permissions are enforced through a separate controller callback.

The health check endpoint (`GET /up`) remains publicly accessible.

## API Endpoints

All user endpoints require a valid bearer token.

Before running the examples below, load the tokens into your terminal from the project directory:

```bash
source .env
```

### List Users

`GET /users`

Returns a JSON array of all users.

```bash
curl http://localhost:3000/users \
  -H "Authorization: Bearer $API_READ_TOKEN"
```

Example response (`200 OK`):

```json
[
  {
    "id": 1,
    "first_name": "John",
    "last_name": "Doe",
    "date_of_birth": "2000-01-01"
  }
]
```

If no users exist, an empty array is returned.

### Create a User

`POST /users`

Requires a write token. All three user attributes are required.

```bash
curl -X POST http://localhost:3000/users \
  -H "Authorization: Bearer $API_WRITE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "first_name": "John",
      "last_name": "Doe",
      "date_of_birth": "2000-01-01"
    }
  }'
```

Example response (`201 Created`):

```json
{
  "id": 1,
  "first_name": "John",
  "last_name": "Doe",
  "date_of_birth": "2000-01-01"
}
```

### Update a User

`PATCH /users/:id`

Requires a write token. Supports partial updates without requiring the client to resend unchanged attributes.

```bash
curl -X PATCH http://localhost:3000/users/1 \
  -H "Authorization: Bearer $API_WRITE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "first_name": "Jane"
    }
  }'
```

Replace `1` with the ID returned when creating a user.

Example response (`200 OK`):

```json
{
  "id": 1,
  "first_name": "Jane",
  "last_name": "Doe",
  "date_of_birth": "2000-01-01"
}
```

### Error Responses

Handled API errors are returned in JSON format.

Example validation error:

```json
{
  "errors": ["First name can't be blank"]
}
```

| Status Code | Description |
|---|---|
| 200 OK | Successful retrieval or update |
| 201 Created | User successfully created |
| 400 Bad Request | Missing or invalid request parameters |
| 401 Unauthorized | Missing or invalid credentials |
| 403 Forbidden | Insufficient permissions |
| 404 Not Found | Requested user does not exist |
| 422 Unprocessable Content | User validation failed |

## Running the Tests

With the Docker container running, execute:

```bash
docker compose exec -e RAILS_ENV=test api bundle exec rspec
```

The test suite runs against a separate test database.

The application includes RSpec examples covering:

- User model validations
- Successful user creation, retrieval and updates
- Authentication with valid, invalid and missing tokens
- Read and write access restrictions
- Invalid request parameters
- Requests for non-existent users
- Prevention of unauthorised database modifications
- Cache control for responses containing personal information

All examples pass inside the Docker environment.

## Code Quality and Security

The following checks can be run inside the Docker container:

```bash
docker compose exec api bundle exec rubocop
docker compose exec api bundle exec brakeman
docker compose exec api bundle exec bundler-audit check --update
```

Results at the time of verification:

- RuboCop: 30 files inspected, no offences detected.
- Brakeman: no security warnings.
- Bundler Audit: no known dependency vulnerabilities found.

During development, Brakeman identified a security vulnerability in Ruby 4.0.5. The runtime was upgraded to Ruby 4.0.10, and all tests and security checks were subsequently rerun successfully.

## Design Decisions and Trade-offs

### Persistence

SQLite was chosen to provide persistence without introducing the complexity of a separate database service. It is sufficient for the scope of this exercise and simplifies the Docker setup.

### Data Integrity and Validation

All three user attributes are required. This is enforced through both Active Record presence validations and database-level NOT NULL constraints.

Model validations provide meaningful feedback to API clients, while database constraints protect data integrity even when model validations are bypassed.

Date of birth is also validated to prevent future dates.

### API Design

The API follows REST conventions, using HTTP methods and status codes to communicate the outcome of each operation.

PATCH was chosen for updates because clients should be able to modify individual attributes without resending the entire user resource.

### Input and Output Control

Strong parameters explicitly define which attributes clients are permitted to modify.

JSON serialisation explicitly defines which attributes are exposed in API responses, preventing unintended exposure of additional database fields in the future.

### Cache Control

User records contain personal information. The API sets Cache-Control: no-store to instruct HTTP caches not to store these responses.

### Application Architecture

The implementation follows standard Rails conventions, keeping validation in the model and request handling in the controllers.

Additional abstraction layers, such as service objects, form objects and dedicated serializers, were not introduced because the current business logic is straightforward.

### Docker

Docker Compose provides a reproducible local environment with minimal setup. The container runs as a non-root user, and database preparation is handled automatically on startup.

The Docker configuration is intended for local development rather than production deployment.

## Limitations and Future Improvements

The implementation intentionally prioritises the core requirements and keeps complexity appropriate for the scope of the exercise.

With additional time or production requirements, the following improvements could be considered:

- Authentication: introduce individual client credentials,
  token expiration, rotation and revocation.
- Security: enforce HTTPS, introduce rate limiting and add
  audit logging for user modifications.
- Persistence: consider PostgreSQL if concurrent write operations
  or increased scalability become requirements.
- API scalability: introduce pagination and filtering for
  the user listing endpoint.
- Error handling: introduce structured error codes and more
  granular field-level validation responses.
- Testing: expand coverage of edge cases and integrate
  automated tests into a CI pipeline.
- Deployment: introduce a production-specific Docker configuration
  with a smaller image and production secret management.

### Scope

The optional React SPA was not implemented. Instead, the focus was on delivering a working, tested and documented API with clear authentication and authorisation boundaries.