# Thoven Backend

A Ruby on Rails API backend for the Thoven application - a recreation of the original Thoven platform. This API is designed to work seamlessly with the React frontend (`thoven-frontend`).

> **About Thoven**: This is a recreation of Thoven, an educational platform. You can learn more about the original version at: https://teachingwiththoven.com/

## Tech Stack

- **Ruby**: 3.4.4
- **Rails**: 7 (API-only mode)
- **Database**: PostgreSQL 
- **Testing**: RSpec with Factory Bot, Shoulda Matchers, and Database Cleaner
- **CORS**: Configured for frontend integration

## Development Principles

This project follows these key development principles:

1. **Best Practices**: We maintain high code quality by following Rails and Ruby best practices for organizing and formatting code
2. **Optimal Rails Features**: We leverage Rails' built-in features and conventions whenever possible to maximize efficiency
3. **Optimized SQL Queries**: Database queries are optimized for performance and efficiency
4. **Test-Driven Development**: Comprehensive testing with RSpec to ensure reliability
5. **API-First Design**: Built as a robust API to serve the React frontend application

## Prerequisites

- Ruby 3.4.4 (managed with RVM)
- PostgreSQL 16.9+
- Node.js (for any potential asset compilation)

## Setup

1. **Install dependencies:**
   ```bash
   bundle install
   ```

2. **Setup database:**
   ```bash
   rails db:create
   ```

3. **Run the server:**
   ```bash
   rails server -p 3001
   ```
   The API will be available at `http://localhost:3001`

## Testing

Run the full test suite:
```bash
rspec
```

Run specific tests:
```bash
rspec spec/requests/api/v1/health_check_spec.rb
```

## API Endpoints

### Health Check
- **GET** `/api/v1/health_check` - Returns API health status

Example response:
```json
{
  "status": "healthy",
  "timestamp": "2024-12-10T18:14:00Z",
  "version": "1.0.0",
  "environment": "development"
}
```

## Development

### Adding New Features

1. Generate controllers with RSpec:
   ```bash
   rails generate controller api/v1/YourController action_name
   ```

2. Add routes in `config/routes.rb` under the API v1 namespace

3. Write tests first (TDD approach)

4. Implement the functionality

### Database Migrations

```bash
rails generate migration CreateYourModel
rails db:migrate
```

## CORS Configuration

The API is configured to accept requests from:
- `localhost:3000` (typical React dev server)
- `127.0.0.1:3000`
- `localhost:5173` (Vite dev server)
- `127.0.0.1:5173`

Modify `config/initializers/cors.rb` to add additional origins.

## Project Structure

```
app/
├── controllers/
│   └── api/
│       └── v1/           # API version 1 controllers
├── models/               # ActiveRecord models
└── ...

spec/
├── requests/             # API endpoint tests
├── models/               # Model tests
├── support/              # Test configuration
└── rails_helper.rb      # RSpec Rails configuration
```

## Contributing

1. Write tests for new features
2. Follow Rails and Ruby conventions
3. Keep API responses consistent
4. Update this README for significant changes
