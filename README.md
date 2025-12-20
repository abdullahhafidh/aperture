# Aperture - Multi-Domain API Mapping App

A comprehensive Flutter application that enables users to register domains, map APIs to domains, and configure HTTP methods, headers, and body for each API call. This app provides Postman-like flexibility for managing and testing APIs with advanced features like history tracking, Excel export/import, and OpenAPI spec import.

## Features

- ✅ **Domain Management**: Register and manage multiple domains
- ✅ **API Configuration**: Map APIs to domains with full customization
- ✅ **HTTP Methods**: Support for GET, POST, PUT, PATCH, DELETE
- ✅ **Request Configuration**: Configure headers (key-value pairs) and request body (JSON)
- ✅ **Authentication**: Support for Bearer Token, Basic Auth, and API Key
- ✅ **API Execution**: Execute APIs and view detailed responses
- ✅ **Call History**: Automatic tracking of all API calls with request/response details
- ✅ **Excel Export/Import**: Export all data to Excel and import back using the same template
- ✅ **OpenAPI Import**: Import APIs directly from OpenAPI/Swagger specification files
- ✅ **Offline Support**: Local SQLite database for offline access
- ✅ **Secure Storage**: Secure storage for authentication keys
- ✅ **Cross-Platform**: Works on Android, iOS, Web, and Windows

## Architecture

- **Frontend**: Flutter with Material Design 3
- **State Management**: Provider pattern
- **Database**: 
  - SQLite (sqflite) for mobile platforms
  - SharedPreferences for web platform
- **HTTP Client**: http and dio packages
- **Secure Storage**: flutter_secure_storage
- **Export/Import**: Excel file support with excel package
- **OpenAPI**: YAML/JSON parsing for OpenAPI spec import

## Database Schema

### domains
- `id` (INTEGER, Primary Key)
- `domain` (VARCHAR(255))
- `created_at` (TIMESTAMP)

### apis
- `id` (INTEGER, Primary Key)
- `api_name` (VARCHAR(255))
- `api_endpoint` (VARCHAR(255))
- `method` (VARCHAR(10))
- `auth_type` (VARCHAR(50))
- `auth_key` (VARCHAR(255))
- `headers` (TEXT, JSON string)
- `body_template` (TEXT, JSON string)
- `created_at` (TIMESTAMP)

### domain_api_map
- `id` (INTEGER, Primary Key)
- `domain_id` (INTEGER, Foreign Key)
- `api_id` (INTEGER, Foreign Key)
- `created_at` (TIMESTAMP)

### api_call_history
- `id` (INTEGER, Primary Key)
- `api_id` (INTEGER, Foreign Key)
- `api_name` (VARCHAR(255))
- `endpoint` (VARCHAR(255))
- `method` (VARCHAR(10))
- `request_headers` (TEXT, JSON string)
- `request_body` (TEXT)
- `status_code` (INTEGER)
- `response_headers` (TEXT, JSON string)
- `response_body` (TEXT)
- `is_success` (INTEGER)
- `error_message` (TEXT)
- `created_at` (TIMESTAMP)
- `duration_ms` (INTEGER)

## Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Dart SDK (>=3.10.4)
- Android Studio / Xcode (for mobile development)
- Visual Studio (for Windows desktop development)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd aperture
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

## Usage

### Managing Domains

1. **Add a Domain**: 
   - Tap the + button on the home screen
   - Enter domain name (e.g., `api.example.com`)
   - Save

2. **Edit/Delete Domain**: 
   - Tap the menu (three dots) on a domain card
   - Select Edit or Delete

### Managing APIs

1. **Add an API**: 
   - Navigate to a domain
   - Tap the + button
   - Configure:
     - API name
     - HTTP method (GET, POST, PUT, PATCH, DELETE)
     - API endpoint URL
     - Headers (key-value pairs)
     - Authentication (optional)
     - Request body (for POST, PUT, PATCH)

2. **Execute an API**: 
   - Tap on an API or use the menu to execute
   - View the response with status code, headers, and body
   - Copy response data to clipboard
   - View execution history

### API Call History

1. **View History**: 
   - Tap the history icon in the API execution screen (for API-specific history)
   - Or use menu → "View All History" (for all API calls)

2. **History Features**: 
   - View complete request/response details
   - See execution time and duration
   - Filter by API
   - Delete individual entries or clear all

### Excel Export/Import

1. **Export to Excel**: 
   - Tap menu (three dots) → "Export to Excel"
   - File downloads/saves automatically
   - Contains three sheets: Domains, APIs, Domain-API Mappings

2. **Import from Excel**: 
   - Tap menu → "Import from Excel"
   - Select the exported Excel file
   - View import results with counts and any errors

### OpenAPI Spec Import

1. **Import from OpenAPI**: 
   - Tap menu → "Import from OpenAPI Spec"
   - Enter base URL (e.g., `https://api.example.com`)
   - Select OpenAPI spec file (JSON or YAML)
   - All endpoints are automatically imported with configurations

2. **Supported OpenAPI Features**: 
   - Paths and operations
   - Request bodies with JSON schemas
   - Header parameters
   - Security schemes (Bearer, Basic, API Key)
   - Server URLs

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── domain.dart
│   ├── api.dart
│   ├── domain_api_map.dart
│   └── api_call_history.dart
├── providers/                # State management
│   ├── domain_provider.dart
│   └── api_provider.dart
├── services/                 # Business logic
│   ├── database_service.dart
│   ├── http_service.dart
│   ├── secure_storage_service.dart
│   ├── export_service.dart
│   ├── import_service.dart
│   └── openapi_import_service.dart
└── screens/                  # UI screens
    ├── home_screen.dart
    ├── domains_screen.dart
    ├── add_edit_domain_screen.dart
    ├── apis_screen.dart
    ├── add_edit_api_screen.dart
    ├── execute_api_screen.dart
    └── api_call_history_screen.dart
```

## CI/CD

### GitHub Actions

The project includes a GitHub Actions workflow (`.github/workflows/build-apk.yml`) that:
- Automatically builds Android APKs on push/PR
- Creates both universal and split APKs (ARM 32-bit, ARM 64-bit, x86_64)
- Uploads APKs as downloadable artifacts
- Provides build summaries

**To use:**
1. Push to `main`, `master`, or `develop` branches
2. Or manually trigger via "Run workflow" in Actions tab
3. Download APKs from the workflow artifacts

## Security

- Authentication keys stored securely using `flutter_secure_storage`
- Domain and API input validation
- SQL injection protection through parameterized queries
- Secure handling of sensitive data

## Supported HTTP Methods

- GET
- POST
- PUT
- PATCH
- DELETE

## Authentication Types

- Bearer Token
- Basic Auth
- API Key

## Platform Support

- ✅ Android
- ✅ iOS
- ✅ Web
- ✅ Windows Desktop
- ✅ Linux Desktop (with setup)
- ✅ macOS Desktop (with setup)

## Dependencies

### Core
- `flutter`: SDK
- `provider`: State management
- `sqflite`: SQLite database (mobile)
- `shared_preferences`: Local storage (web)
- `http`: HTTP client
- `dio`: Advanced HTTP client with interceptors
- `flutter_secure_storage`: Secure key storage

### Export/Import
- `excel`: Excel file creation
- `file_picker`: File selection
- `open_filex`: File opening
- `yaml`: YAML parsing for OpenAPI

## Development

### Running Tests
```bash
flutter test
```

### Building for Production
```bash
# Android
flutter build apk --release

# iOS
flutter build ios --release

# Web
flutter build web --release

# Windows
flutter build windows --release
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is licensed under the MIT License.

## Changelog

### Version 1.0.0
- Initial release
- Domain and API management
- HTTP method configuration
- Headers and body configuration
- Authentication support
- API execution
- Excel export/import
- OpenAPI spec import
- API call history tracking
- Cross-platform support
