<<<<<<< HEAD
# UB-1008
=======
# 🌾 KrishiKarya — Agricultural Session Management Platform

> A full-stack mobile application connecting **land owners** with **agricultural agents** to manage farming sessions, track milestone progress, and ensure verified, geo-tagged proof of work.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Tech Stack](#tech-stack)
- [Features by Role](#features-by-role)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [API Reference](#api-reference)
- [Database Schema](#database-schema)
- [Environment Setup](#environment-setup)
- [Troubleshooting](#troubleshooting)

---

## Overview

KrishiKarya bridges the gap between farm land owners and skilled agricultural agents. Owners create farming sessions with defined milestones and budgets; agents accept sessions, plan and execute milestone tasks, submit geo-tagged photo proof, and owners verify and approve the work.

### Key Workflow

```
Owner → Creates Session → Assigns Agent
      → Agent Accepts → Plans Milestones
      → Agent Executes → Submits Geo-tagged Proof
      → Owner Reviews → Approves/Rejects
      → Session Completed → Final Report Generated
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Mobile Frontend** | Flutter (Dart) |
| **Backend API** | PHP (REST API) |
| **Database** | MySQL |
| **Maps** | Flutter Map (OpenStreetMap) |
| **AI Chatbot** | OpenAI GPT-3.5 Turbo |
| **PDF Generation** | `pdf` + `printing` packages |
| **Geo-location** | `geolocator` package |
| **Image Capture** | `image_picker` package |
| **Auth** | Bearer Token (email-based) |

---

## Features by Role

### 👨‍🌾 Land Owner

| Feature | Description |
|---|---|
| **Registration & Verification** | Sign up, submit KYC documents for admin approval |
| **Land Management** | Add lands with GPS coordinates, soil type, survey number, and area |
| **Session Creation** | Create multi-step farming sessions with budget, payment type, and milestones |
| **Agent Assignment** | Browse available agents by proximity, rating, and availability |
| **Session Tracking** | Monitor milestone progress with visual progress tracker |
| **Milestone Review** | Approve or reject agent's submitted proof with remarks |
| **AI Chatbot** | In-app agricultural assistant powered by GPT-3.5 Turbo |
| **Final Report** | View and download PDF summary of completed session |
| **Profile & Stats** | View farming statistics including total sessions and milestones |

### 🧑‍💼 Agricultural Agent

| Feature | Description |
|---|---|
| **Profile Setup** | Register, await admin approval, set availability status |
| **Session Management** | View, accept, or reject assigned sessions |
| **Milestone Planning** | Plan each milestone with task description and estimated cost |
| **Proof Submission** | Capture geo-tagged photo proof with coordinates verified on device |
| **Auto Geo-tagging** | Location is automatically captured when opening the completion dialog |
| **Dashboard Stats** | View assigned, completed, and pending session counts |

### 🛡️ Admin

| Feature | Description |
|---|---|
| **Owner Verification** | Review and approve/reject submitted KYC documents |
| **Agent Management** | Approve or reject new agent registrations |
| **Platform Overview** | Monitor all owners, agents, and sessions |

---

## Project Structure

```
krishikarya/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── user.dart
│   ├── services/
│   │   ├── api_service.dart          # All HTTP calls to the PHP backend
│   │   └── chatbot_service.dart      # OpenAI GPT integration
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── login_screen.dart
│   │   │   └── register_screen.dart
│   │   ├── splash_screen.dart
│   │   ├── admin/
│   │   │   ├── admin_dashboard.dart
│   │   │   └── owner_verifications_tab.dart
│   │   ├── agent/
│   │   │   └── agent_dashboard.dart  # Sessions, milestones, geo-proof
│   │   ├── owner/
│   │   │   ├── owner_dashboard.dart
│   │   │   ├── my_sessions_screen.dart
│   │   │   ├── session_details_screen.dart
│   │   │   ├── create_session_screen.dart
│   │   │   ├── add_land_screen.dart
│   │   │   ├── chatbot_screen.dart
│   │   │   ├── owner_profile_screen.dart
│   │   │   └── owner_verification_dialog.dart
│   │   └── shared/
│   │       ├── agreement_screen.dart
│   │       └── final_report_screen.dart
│   └── widgets/
│       └── milestone_progress_tracker.dart
│
├── agri_api/                          # PHP Backend
│   ├── config/
│   │   ├── database.php
│   │   └── cors.php
│   ├── utils/
│   │   ├── middleware.php            # Auth + role-based access
│   │   └── response.php             # Standardized JSON responses
│   ├── auth/
│   │   ├── login.php
│   │   └── register.php
│   ├── owner/
│   │   ├── create_session.php
│   │   ├── assign_agent.php
│   │   ├── get_sessions.php
│   │   ├── session_details.php
│   │   ├── approve_milestone.php
│   │   ├── reject_milestone.php
│   │   ├── get_available_agents.php
│   │   ├── get_agents_by_land_address.php
│   │   ├── add_land.php
│   │   ├── get_lands.php
│   │   └── submit_verification.php
│   ├── agent/
│   │   ├── assigned_sessions.php
│   │   ├── start_milestone.php
│   │   ├── upload_milestone_proof.php
│   │   ├── mark_milestone_complete.php
│   │   └── reject_session.php
│   ├── admin/
│   │   └── ...
│   ├── uploads/
│   │   └── milestones/              # Uploaded proof images
│   ├── fix_schema.php               # DB migration helper script
│   └── update_database.php
│
├── android/
│   └── app/src/main/
│       └── AndroidManifest.xml      # Location permissions declared here
├── database_schema.sql              # Full DB schema
└── pubspec.yaml
```

---

## Getting Started

### Prerequisites

- Flutter SDK (≥ 3.10.4)
- PHP 8.x + MySQL (e.g., XAMPP or LARAGON)
- Android Studio or VS Code

### 1. Clone the Repository

```bash
git clone <your-repo-url>
cd krishikarya
```

### 2. Set Up the Backend

1. Copy the `agri_api/` folder to your web server root (e.g., `C:/xampp/htdocs/agri_api`)
2. Import the database:
   ```sql
   -- Run database_schema.sql in your MySQL client
   SOURCE database_schema.sql;
   ```
3. Update `agri_api/config/database.php` with your DB credentials:
   ```php
   private $host = "localhost";
   private $db_name = "krishikarya_db";
   private $username = "root";
   private $password = "";
   ```
4. Run the schema migration script in your browser:
   ```
   http://localhost/agri_api/fix_schema.php
   ```

### 3. Configure the Flutter App

Update the base URL in `lib/services/api_service.dart`:

```dart
static const String baseUrl = 'http://YOUR_SERVER_IP/agri_api';
// For emulator use: http://10.0.2.2/agri_api
// For physical device: http://192.168.x.x/agri_api
```

> **Note:** Replace `YOUR_SERVER_IP` with your machine's local IP address when testing on a physical device.

### 4. Install Flutter Dependencies

```bash
flutter pub get
```

### 5. Run the App

```bash
flutter run
```

---

## API Reference

All API responses follow a standard JSON envelope:

```json
{
  "success": true,
  "message": "Operation successful",
  "data": { ... }
}
```

### Authentication

All protected endpoints require a `Bearer` token in the `Authorization` header:

```
Authorization: Bearer user@email.com
```

### Key Endpoints

| Method | Endpoint | Role | Description |
|---|---|---|---|
| `POST` | `/auth/login.php` | Public | Login and get user data |
| `POST` | `/auth/register.php` | Public | Register a new user |
| `GET` | `/owner/get_lands.php` | Owner | Fetch all lands for the owner |
| `POST` | `/owner/add_land.php` | Owner | Add a new land parcel |
| `POST` | `/owner/create_session.php` | Owner | Create a farming session |
| `GET` | `/owner/get_sessions.php` | Owner | Get all sessions |
| `GET` | `/owner/session_details.php` | Owner | Get full session + milestone details |
| `POST` | `/owner/assign_agent.php` | Owner | Assign an agent to a session |
| `POST` | `/owner/approve_milestone.php` | Owner | Approve a completed milestone |
| `POST` | `/owner/reject_milestone.php` | Owner | Reject a completed milestone |
| `GET` | `/agent/assigned_sessions.php` | Agent | Get sessions assigned to agent |
| `POST` | `/agent/start_milestone.php` | Agent | Plan & start a milestone |
| `POST` | `/agent/upload_milestone_proof.php` | Agent | Upload geo-tagged proof (multipart) |
| `POST` | `/agent/mark_milestone_complete.php` | Agent | Mark milestone as complete |

---

## Database Schema

### Core Tables

| Table | Purpose |
|---|---|
| `users` | All users (owners, agents, admins) |
| `land_details` | Owner's registered land parcels |
| `sessions` | Farming sessions linking owner, agent, and land |
| `milestones` | Individual task milestones within a session |
| `milestone_logs` | Agent's submitted proof (image + notes + GPS) |
| `verifications` | Owner KYC document submissions |

### Key Columns

**`sessions`**

| Column | Type | Description |
|---|---|---|
| `budget_min` | DECIMAL | Minimum budget range |
| `budget_max` | DECIMAL | Maximum budget range |
| `payment_type` | ENUM | `fixed` or `milestone` |

**`milestones`**

| Column | Type | Description |
|---|---|---|
| `agent_planned_description` | TEXT | Agent's work plan description |
| `agent_planned_cost` | DECIMAL | Agent's planned cost for milestone |
| `owner_remarks` | TEXT | Owner's rejection/remark text |

**`milestone_logs`**

| Column | Type | Description |
|---|---|---|
| `proof_image` | VARCHAR | Path to uploaded proof image |
| `latitude` | DECIMAL | GPS latitude of agent at submission |
| `longitude` | DECIMAL | GPS longitude of agent at submission |

---

## Environment Setup

### Android Permissions

The following permissions are required and already declared in `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

> **Important:** The app will prompt for location permission on first launch of the Agent Dashboard.

### AI Chatbot Configuration

The chatbot uses OpenAI's GPT-3.5 Turbo model. The API key is configured in `lib/services/chatbot_service.dart`:

```dart
// Replace with your actual OpenAI API key
static const String _apiKey = 'sk-...';
```

> ⚠️ For production, move the API key to a secure environment variable or backend proxy.

---

## Troubleshooting

### `FormatException` on Agent Dashboard

**Cause:** The database is missing required columns added in later schema versions.

**Fix:** Visit `http://localhost/agri_api/fix_schema.php` in your browser to run the migration.

### Geo-tagging Not Captured

**Cause:** Location permissions not granted or GPS signal unavailable.

**Fix:**
1. Ensure `ACCESS_FINE_LOCATION` is in `AndroidManifest.xml`.
2. Grant the permission when prompted on app startup.
3. If permanently denied, tap **"Capture Failed (Tap to Retry)"** → **"SETTINGS"** button and enable location for KrishiKarya.
4. On emulators, set a mock location via **Extended Controls → Location**.

### Upload Fails / "Invalid JSON" Error

**Cause:** The `agri_api/uploads/milestones/` directory doesn't exist or the PHP server returned an error page.

**Fix:**
1. Create the directory: `agri_api/uploads/milestones/`
2. Ensure it is writable by the web server.
3. Check PHP error logs for detailed messages.

### Agent Not Visible in Assignment List

**Cause:** Agent does not have `status = 'approved'` and `availability = 1` in the `users` table.

**Fix:** Admin must approve the agent from the Admin Dashboard. The agent must also set themselves as available.

---

## Screenshots

> _Add screenshots of the app here_

| Owner Dashboard | Agent Dashboard | Milestone Proof |
|---|---|---|
| _(screenshot)_ | _(screenshot)_ | _(screenshot)_ |

---

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Commit your changes (`git commit -m 'Add my feature'`)
4. Push to the branch (`git push origin feature/my-feature`)
5. Open a Pull Request

---

## License

This project is developed as part of an academic project. All rights reserved.

---

*Built with ❤️ using Flutter + PHP*
>>>>>>> 2284e02 (Krishi karya final)
