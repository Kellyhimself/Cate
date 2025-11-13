# Tr Cate ECD Academy

Unified early childhood digital learning platform for the Kenyan market, built with Flutter (mobile & web) and FastAPI.

## Getting Started

### Prerequisites
- Flutter 3.24+
- Python 3.11+
- Docker (for backend services)
- PostgreSQL (local or container)

### Project Structure
```
flutter/   # Flutter application (Android, iOS, Web)
backend/   # FastAPI backend with PostgreSQL + Docker
```

### Setup

#### Flutter
```
cd flutter
cp .env.example .env
flutter pub get
flutter pub get
flutter run
```

#### Backend
```
cd backend
cp .env.example .env
python -m venv .venv
.\.venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --reload
```

Alternatively, run with Docker:
```
docker compose up --build
```

### Environment Variables
- `backend/.env` → copy from `.env.example`, set Firebase admin + Daraja credentials.
- `flutter/.env` → copy from `.env.example`, set Firebase web config + backend URL.

### Deployment Targets
- Flutter web → Firebase Hosting
- FastAPI → Render.com (free tier)

## MVP Scope
- Firebase phone authentication for parents
- Age-based onboarding with tailored plans
- M-Pesa Daraja STK Push for subscriptions and bookings
- Video content via Firebase Storage + YouTube embeds
- Teacher dashboard for content and session management

## Core Flow (MVP)
1. Parent selects a plan based on child age.
2. Phone number login via Firebase Authentication (SMS OTP).
3. Backend issues M-Pesa STK Push for subscription payment.
4. Upon confirmation, parent accesses media library and live class links.

## Notes
- Populate Firebase service account credentials in `backend/.env`.
- Provide Firebase web config and backend URL in `flutter/.env`.
- Use Safaricom Daraja sandbox credentials (`BusinessShortCode=174379`) during development.

