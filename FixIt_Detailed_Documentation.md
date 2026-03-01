# FixIt - Services Marketplace (MVP)
## Comprehensive State & Architecture Documentation

This document outlines the current state, architecture, code implementations, bug resolutions, and application flows achieved for the FixIt platform MVP up to the current progress point.

---

### 1. High-Level System Architecture
FixIt is a real-time service marketplace designed to connect **Clients** with local **Workers** (Plumbers, Electricians, Carpenters, AC Repairers) dynamically. 

The immediate technology stack consists of three core pillars:
1. **Database:** PostgreSQL with PostGIS extension running via Docker container.
2. **Backend:** Java 17 / Spring Boot 3.2.4 REST API & STOMP WebSocket Server.
3. **Frontend:** Flutter 3 Web Application (optimized currently for Desktop Chrome testing).

---

### 2. Database Schema (PostgreSQL/PostGIS)
Managed automatically on initialization via `docker/init.sql`.

*   **`app_user`**: Holds both Clients and Workers. 
    *   *Columns:* `id`, `name`, `email`, `password_hash`, `role` (CLIENT/WORKER), `profession`, `location` (PostGIS `geometry(Point)` type), `wallet_balance`, `is_available`.
*   **`job_request`**: Defines a job submitted by a client.
    *   *Columns:* `id`, `client_id`, `category` (PLUMBER, ELECTRICIAN, etc.), `description`, `location` (Point), `address_label`, `proposed_price`, `status` (OPEN, IN_PROGRESS, REJECTED, EXPIRED).
*   **`bid`**: Represents a worker's offer to fulfill an active `job_request`.
    *   *Columns:* `id`, `job_request_id`, `worker_id`, `amount`, `message`, `status`.

**Seeded Mock Data:** The database contains initial mock users (`mm@mm.mm` as a Client, `a@a.a` dynamically injected as a Plumber Worker) and multiple mock `OPEN` jobs injected into the database to test UI population.

---

### 3. Backend Implementation (Spring Boot)

#### A. Security Model
*   **JWT Stateless Authentication:** Handled via custom `JwtAuthFilter`. We have migrated away from session cookies (`SessionCreationPolicy.STATELESS`).
*   **Endpoint Access:**
    *   `POST /api/auth/**`: Whitelisted (Login / Register).
    *   `/ws/**`: Whitelisted for establishing WebSocket connections.
    *   **All other endpoints** require a valid `Bearer` Token. 
    *   Method-level security operates via `@PreAuthorize("hasRole('CLIENT')")` tags inside controllers and services to strict privilege boundaries.

#### B. Core Modules
*   **JobController / JobService:** 
    *   `POST /api/jobs`: Registers a job from a CLIENT.
    *   `GET /api/jobs/my`: Fetches history for a CLIENT.
    *   `GET /api/jobs?category={X}`: Fetches all `OPEN` active jobs for a specific worker profession.
*   **WebSocket Broker:** Uses SockJS as a fallback stream logic to avoid browser strictures. 

---

### 4. Frontend Implementation (Flutter)

#### A. Architecture Layering
*   **Dependency Injection & State:** Implemented via `flutter_riverpod`. `providers.dart` exposes all core network elements (Dio, AuthRepository, TokenStorage). 
*   **Routing:** Handled via `go_router` which forces authentication redirection states if `hasToken` equates to false.

#### B. Application Flow Achieved
1. **Client Flow:** 
    *   User authenticates -> Routed to `/client/home`.
    *   Map renders based on initialized GPS location (`Geolocator`). 
    *   Client pins location, selects a category (Plumber), enters a description & price, and submits.
    *   App dynamically transitions to the Live Tracking UI waiting for incoming Worker bids (via WebSocket `user/queue/bids` listener - *Phase 2 pending logic*).
2. **Worker Flow (Pro Mode):**
    *   User authenticates -> Routed to `/worker/home`.
    *   UI queries `GET /api/jobs?category={profession}` to pre-populate existing `OPEN` jobs on screen.
    *   Worker switches "Online" utilizing the header toggle switch. Connects WebSocket to `/topic/jobs/{profession}`.
    *   Live feed dynamically stacks newly broadcasted Jobs pushed from SpringBoot onto the screen in real-time.

---

### 5. Automation & Bash Scripts
To seamlessly manage the containerized, API, and UI layers on a singular macOS machine, we structured specific orchestration scripts:

*   **`run_all.sh`**: The bootstrapping script. Verifies database containers, deletes orphaned SpringBoot `8080` processes, runs Maven `spring-boot:run` isolated in the background, and triggers Flutter natively in the foreground via macOS Chrome.
*   **`down_all.sh`**: Graceful teardown. Performs regex process hunting to kill ports `8080` and `8081` immediately. *(Modified locally to leave the Docker PostgreSQL container alive to drastically optimize restart speeds and preserve un-committed state data between debug cycles).*
*   **`restart_all.sh`**: Complete stack flush. Executes `down_all.sh` followed by `run_all.sh`.
*   **`restart_backend.sh` & `restart_frontend.sh`**: Granular scripts tailored to hot-swap exactly one domain of the stack without crashing the counterpart.

---

### 6. Technical Bugs Identified and Remedied

To reach this operational state, several deeply nested issues were uncovered and resolved:

#### 1. Security Misconfiguration (`NullPointerException` Crash Loop)
*   **Issue:** The Spring Boot backend would randomly crash and throw 500 errors regarding `principal.getUsername() is null`. This was causing the Flutter "Scanning for jobs..." spinner to freeze indefinitely because the JSON response from the server failed.
*   **Root Cause:** In `SecurityConfig.java`, we erroneously permitted `/**` paths under `GET /api/jobs`. When Flutter experienced token-drop bugs, it fired unauthenticated requests to `/api/jobs/my`. Because the path was permitted, Spring let it bypass the JWT Filter, leading to a fatal crash when the `JobController` inherently assumed a user context was present.
*   **Resolution:** Modified SecurityConfig to uniquely whitelist only explicitly public paths (`/api/jobs`, `/api/jobs/{id}`) instead of wildcards. Restricted `/my` back under the required authentication umbrella.

#### 2. macOS Chromium Developer "OperationError" (Flutter Black Screen)
*   **Issue:** Launching Flutter Web via Chrome resulted in an instant black screen throwing an un-catchable `RethrownDartError: OperationError` within the dart async patch runtime.
*   **Root Cause:** The application was utilizing `flutter_secure_storage` to save API authentication tokens. When developing and hot-reloading Flutter on macOS Web builds, Chrome severely restricts the Web Crypto API, rendering Secure Enclave keychain operations invalid inside non-HTTPS localhost instances.
*   **Resolution:** Migrated `TokenStorage` entirely off of `flutter_secure_storage` exclusively onto standard `shared_preferences` resolving all browser encryption limits for local debugging.

#### 3. Client Geolocator Polling Freeze
*   **Issue:** Pressing the Map "Location" button on the client dashboard would permanently freeze the application.
*   **Root Cause:** `Geolocator.getCurrentPosition()` permanently hangs in Chrome Desktop if there are no physical GPS hooks or Developer Console coordinates mocked. 
*   **Resolution:** Patched the `CreateJobScreen` geolocation plugin wrapper with a strict 5-second `timeLimit` parameter to forcefully catch timeout exceptions and grace out rather than blocking the UI renderer forever.

#### 4. Blank Real-time Feed on Worker Initialization
*   **Issue:** A worker logging into the Dashboard would successfully connect their WebSocket channel, but their dashboard would remain completely empty despite there being `OPEN` jobs injected directly into the active Database. 
*   **Root Cause:** The STOMP WebSocket implementation streams exclusively *new* occurrences. We had implemented zero backend and UI bridge logic to query historical requests present prior to the WebSocket connection.
*   **Resolution:** 
    *   Authored `@Query` for `findByStatusAndCategoryOrderByCreatedAtDesc` in `JobRequestRepository`.
    *   Exposed standard REST loop in `JobController` taking a `category` parameter.
    *   Wrapped standard REST fallback in `job_notifier.dart` (`loadWorkerJobs`) to seed the active list.
    *   Hooked `WorkerHomeScreen` to execute `loadWorkerJobs` automatically off the `initState` hook when transitioning Online.
