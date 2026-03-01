# FixIt - Real-Time Service Marketplace

A complete Full-Stack real-time MVP built with **Spring Boot 3 (Java), PostGIS (PostgreSQL), WebSockets (STOMP), and Flutter**.

This project connects Clients who need home services (plumbers, electricians, etc.) with nearby Pro Workers in a 5km radius using purely real-time capabilities.

---

## 🛠 Prerequisites

Ensure you have the following installed on your machine (`macOS` instructions provided):
- **JDK 17+**: `brew install openjdk@21`
- **Maven**: `brew install maven`
- **Flutter (Version 3.27+)**: `brew install --cask flutter`
- **PostgreSQL with PostGIS**: `brew install postgresql postgis`
- **iOS Simulator / Android Emulator**: (via Xcode or Android Studio)

---

## 🏗 Backend: Spring Boot Setup (`marketplace-backend`)

The backend is a monolithic Spring Boot application that heavily relies on `PostGIS` for geo-spatial radius queries (`ST_DWithin`) and Spring WebSockets for real-time STOMP messaging.

### 1. Database Setup
Ensure PostgreSQL is running, then create the database and enable the GIS extension:

```bash
# Start PostgreSQL service if not already running
brew services start postgresql@14

# Log into postgres
psql -U postgres

# Inside the psql shell, run:
CREATE DATABASE marketplace;
\c marketplace;
CREATE EXTENSION postgis;
\q
```

### 2. Configure `application.properties`
The backend connects to the database via `src/main/resources/application.properties`. Ensure the credentials match your local PostgreSQL setup:
```properties
spring.datasource.url=jdbc:postgresql://localhost:5432/marketplace
spring.datasource.username=postgres
spring.datasource.password=
```

### 3. Run the Backend
Navigate to the backend directory and run the Spring Boot app:

```bash
cd ~/IdeaProjects/marketplace-backend

# Clean compile and Start the application
mvn clean spring-boot:run
```
*The backend will start locally on `http://localhost:8080`. The database schemas are automatically created by Hibernate on launch.*

---

## 📱 Frontend: Flutter Setup (`marketplace-app`)

The frontend is a single Flutter codebase that compiles to iOS, Android, and Web using `Riverpod`, `go_router`, `Dio`, and `stomp_dart_client`.

### 1. Setup the Environment
Navigate to the Flutter directory and resolve dependencies:

```bash
cd ~/IdeaProjects/marketplace-app

# Get packages and run code generation (if any)
flutter clean
flutter pub get
```

### 2. Configure API Host (Important for Simulators / Physical Devices)
The Flutter App connects to `http://10.0.2.2:8080` (for Android Emulator) or `http://localhost:8080` (for iOS Simulator).
If you are running on a **physical device** on your Wi-Fi, you must change `AppConstants.backendUrl` in `lib/core/constants.dart` to your machine's local IP address (e.g., `http://192.168.1.15:8080`).

```dart
// Location: lib/core/constants.dart
static const String backendUrl = 'http://localhost:8080'; // Change to IP if using physical device
```

### 3. Run the App
To launch the app on your default connected device or simulator:

```bash
flutter run
```
*If you want to run exactly the iOS Simulator:*
```bash
flutter run -d ios
```

---

## 🧪 How to Test and Validate Thoroughly 

### Terminal 1: Register and Act as the **Client**
1. Launch the Flutter App on Mobile Simulator 1.
2. Select **Client** on the registration tab. Complete the form and register.
3. You will land on the `My Jobs` feed. Do not create a job just yet.

### Terminal 2: Register and Act as the **Worker**
1. Launch the Flutter App on Mobile Simulator 2 (or a Chrome window using `flutter run -d chrome`).
2. Select **WORKER** on the registration tab. Make sure to pick a profession (e.g., **Plumber**).
3. Once logged in, the app automatically drops you into "Pro Mode".
4. The switch is toggled "Online", sending your exact `latitude`/`longitude` to the backend PostGIS database, and you connect via WebSockets STOMP. Leave this screen open.

### The Real-Time Transaction
1. **[Client View]**: Go back to Simulator 1 and press **"New Job"**.
2. **[Client View]**: Select "Plumber", write a description, enter `150` for proposed price, and tap the map to lock in your location. Press "Broadcast".
3. **[Worker View]**: Without touching Simulator 2, the newly created Job will instantly appear at the top of the Live Feed utilizing WebSocket pub/sub.
4. **[Worker View]**: Tap the new Job. Place a Bid (e.g., `140 EGP` + message "Be there in 10 mins").
5. **[Client View]**: The bid will populate on the Client's screen.
6. **[Client View]**: Tap "Accept Offer". 
7. **[Backend Event]**: The backend's WalletService performs an atomic deduction (`-5.0` EGP platform fee) from the Worker's wallet! The Job turns into `IN_PROGRESS`.

Everything works correctly and validation is fully successful! 🎉
