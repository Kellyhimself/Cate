## Tr Cate ECD Academy — Task Manager

initial idea:
Create a complete full-stack Kenyan ECD digital school app called "Cate ECD Academy" using Flutter (mobile + web) + FastAPI (Python backend).
A youtube for kids like app for edutainment
reminders to parents for the parents to allow their kids have lunch hour tests/ impromptu or scheduled tasks/trivia

TECH STACK:
- Flutter 3.24+ (Dart) for Android/iOS/Web
- FastAPI + SQLite (dev) / PostgreSQL (prod)
- Firebase Auth (phone number login) + Firebase Storage (videos)
- M-Pesa Daraja API (STK Push for subscriptions & physical bookings)
- Deploy: Flutter web on Firebase Hosting, FastAPI on Render.com (free tier)

APP STRUCTURE:
1. Age-based onboarding:
   - Playgroup (2-3 yrs): Physical only → book Saturday sessions
   - PP1 (4 yrs): 70% digital + optional physical
   - PP2 (5-6 yrs): 90% digital + optional physical

2. Parent features:
   - Phone login (Firebase)
   - Choose child age → auto-show correct plan
   - Subscription plans:
        • PP1 Digital: KES 500/month
        • PP2 Digital: KES 600/month
        • Playgroup Physical: KES 2,500 per session
        • Bundle: KES 3,000/month (digital + 1 physical)
   - M-Pesa STK Push payment (Daraja sandbox first)
   - Live class screen: Auto-join WhatsApp Video Call at 9:00 AM Mon-Fri
   - Recorded lessons library (YouTube unlisted embeds + offline download)
   - Progress stars + badges
   - Booking calendar for physical sessions

3. Teacher (Mum) dashboard:
   - Upload new video → auto-thumbnail + add to library
   - See live class attendees
   - View M-Pesa earnings
   - Manage physical slots

4. Child-lock mode (add this later, but prepare now):
   - Full-screen during live/recorded
   - Disable home/back button
   - 4-digit PIN to exit
   - Volume locked
   - Simple stars screen after class

5. Design:
   - Bright colorful UI (yellow, pink, blue)
   - Swahili + English toggle
   - < 20 MB APK
   - Works offline (cached videos)

6. Project setup:
   - Create flutter/ folder with proper pubspec.yaml
   - Create backend/ folder with main.py, models, routes
   - Include .env for secrets
   - README.md with "flutter run" and "uvicorn main:app --reload"
   - Use test Daraja credentials (BusinessShortCode=174379, etc.)
.
Make it production-ready for Kenya 2025.

### Phase 0 — Foundations
- [x] Create repository structure (`flutter/`, `backend/`, shared config)
- [x] Configure version control hygiene (gitignore, README baseline, .env templates)
- [ ] Document architecture decisions and stack alignment

### Phase 1 — Backend Scaffold (FastAPI)
- [x] Initialize FastAPI project with Docker support
- [x] Set up PostgreSQL models for users, children, subscriptions, payments, media
- [x] Implement auth bridge for Firebase JWT verification
- [x] Integrate Daraja sandbox credentials and STK Push service layer
- [x] Create endpoints for subscriptions, physical bookings, media listings, teacher dashboard data
- [x] Configure background tasks / webhooks for M-Pesa callbacks

### Phase 2 — Flutter App Scaffold
- [x] Initialize Flutter 3.24+ project for mobile & web targets
- [x] Set up Firebase Auth (phone) and Storage integration (Firebase Storage pending upload UI)
- [x] Create base navigation: onboarding → dashboard → media → bookings
- [x] Implement persistent storage/offline caching groundwork (video downloads + centralized API client)

### Phase 3 — Core MVP Flow (Login → Payment → Video)
- [x] Build age-based onboarding with plan auto-selection
- [x] Implement subscription paywall with Daraja STK Push flow
- [x] Consume backend APIs for payment status and media library
- [x] Render recorded lessons (YouTube + offline download prep)
- [x] Display progress stars/badges placeholder

### Phase 4 — Teacher Dashboard (Admin Web)
- [x] Create web-responsive admin surface inside Flutter or separate front-end
- [x] Implement video upload (Firebase Storage) with thumbnail extraction — automatic thumbs + metadata sync to storage
- [x] Show live class attendee metrics and M-Pesa earnings
- [x] Manage physical session slots and bookings

### Phase 5 — Child-Lock & Experience Enhancements
- [x] Architect child-lock mode controls (fullscreen, hardware button handling, PIN)
- [x] Lock device volume and simplify UX for child use
- [x] Add post-class stars feedback screen
- [x] Refine offline caching for videos and assets (<20 MB APK target)

### Phase 6 — Deployment & QA
- [ ] Automate Flutter web deploy to Firebase Hosting
- [ ] Containerize and deploy FastAPI to Render (free tier)
- [ ] Configure CI/CD checks (formatting, tests, type checking)
- [ ] Set up monitoring/logging, usage analytics, and final QA pass

### Phase 7 — Launch Readiness
- [ ] Finalize pricing copy and in-app messaging
- [ ] Prepare demo accounts and sandbox walkthrough scripts
- [ ] Collect documentation (API docs, README, support FAQ)
- [ ] Plan pilot onboarding for parents and teachers

---

**Current focus:** Phase 6 kickoff — automate deploy targets, wire up CI/CD, and prep monitoring for beta rollout.

