# TraceGrid — Comprehensive Technical Context & Academic Evaluation Reference

> **Purpose of This Document:** This document provides an exhaustive, source-code-verified technical specification of the **TraceGrid** repository (`C:\Users\prashanth\Downloads\tracegrid`), prepared for a 5th-semester Undergraduate Research Experience (URE) submission (technical report, presentation, live demonstration, and viva). Every architectural detail, API route, database field, formula, threshold, limitation, and verification claim in this document is derived directly from the repository source code.

---

## 1. Project Fundamentals

### 1.1 Project Title
**TraceGrid — Investigation Operations Dashboard**
*(A Role-Based, Jurisdiction-Scoped, Geospatial Decision-Support Workspace for Missing-Person Investigation Coordination)*

### 1.2 Abstract
TraceGrid is an independent, full-stack investigation operations platform implemented as a modular monolith (`apps/web` + `apps/api`) backed by PostgreSQL and Prisma ORM. It coordinates missing-person case lifecycles (`REPORTED` → `UNDER_REVIEW` → `OPEN` → `CLOSED`), field leads and sightings, operational action items (tasks), chain-of-custody evidence metadata with private local attachment storage, immutable activity timelines and supervisory audit logs, deterministic geospatial decision-support (pairwise velocity-contradiction screening, non-destructive clue exclusion/reconsideration, circular search-zone hypotheses), cross-case pattern analysis, and jurisdiction-scoped operational analytics with formula-injection-safe CSV reporting. Rather than automating investigative conclusions or claiming predictive certainty, TraceGrid enforces human-in-the-loop governance: disproved leads never auto-close parent cases, pending tasks block premature case closure, automated task recommendations require explicit officer acceptance, and analytical outputs carry explicit uncertainty and limitation disclaimers.

### 1.3 Problem Statement
Missing-person investigations require coordinating heterogeneous, high-uncertainty operational artifacts across multiple officers and administrative jurisdictions: initial intake profiles, unverified citizen tips, witness sightings, CCTV/telco/financial clues, physical or digital evidence, and follow-up tasks. Fragmented spreadsheets or ad-hoc logs suffer from:
1. **Unchecked Jurisdictional Leakage:** Lack of strict row-level division scoping across regional offices.
2. **State & Outcome Conflation:** Treating an unverified sighting or a disproved lead as case resolution, or closing a case while critical field tasks remain unfinished.
3. **Unquantified Spatio-Temporal Contradictions:** Accepting physically conflicting sightings (e.g., two distant locations minutes apart) without accounting for sensor/witness spatial uncertainty or travel-mode ceilings.
4. **Destructive Hypothesis Editing:** Deleting or overwriting conflicting clues instead of preserving an auditable exclusion and reconsideration trail.
5. **Weak Chain-of-Custody & Export Hygiene:** Serving attachments from public static folders without clearance checks or SHA-256 checksums, and exporting CSV reports vulnerable to spreadsheet formula injection (`CWE-1236`).

### 1.4 Motivation
Investigative teams need a unified, auditable operations workspace where domain invariants are enforced at the API and database layers, geospatial analysis acts strictly as transparent mathematical decision support (rather than an opaque "black-box prediction"), and every state mutation, attachment access, and analytical exclusion is traceable by supervisors and reviewers.

### 1.5 Objectives
1. **Enforce Domain Lifecycle Invariants:** Separate administrative `CaseState` (`REPORTED`, `UNDER_REVIEW`, `OPEN`, `CLOSED`) from physical `TracingOutcome` (`NOT_TRACED`, `LOCATION_REPORTED`, `LOCATED_VERIFICATION_PENDING`, `TRACED_VERIFIED`, `OTHER_OUTCOME`), preventing premature closure when tasks are pending.
2. **Implement Strict RBAC & Jurisdiction Isolation:** Support 5 operational roles (`CASE_OFFICER`, `SUPERVISOR`, `DATA_CLERK`, `SYSTEM_ADMIN`, `READ_ONLY_REVIEWER`) with database-level pre-query scoping.
3. **Provide Deterministic Geospatial Decision Support:** Compute Great-Circle distances (Haversine), subtract spatial uncertainty bounds, flag velocity contradictions, generate GeoJSON search-zone hypotheses (including competing anchors), and support non-destructive exclusion/reconsideration.
4. **Surface Explainable Cross-Case Patterns & Task Coordination:** Correlate observations/leads across cases using discrete spatial, temporal, and sanitized keyword signals, and generate actionable task recommendations requiring human acceptance.
5. **Deliver Production-Oriented Security & Reporting:** Include fail-closed JWT revocation, magic-byte + SHA-256 attachment validation, dual-tier timelines (general events vs. supervisory audit logs), operational analytics, and RFC-4180 CSV export sanitized against formula injection.

### 1.6 Real-World Use Cases
- **District Police Missing-Persons Unit:** Intake clerks register new cases; officers log leads, execute verification tasks, and catalog evidence; supervisors approve state transitions, reassign officers, and audit logs.
- **Multi-District Supervisory Review (`SYSTEM_ADMIN`):** Compare caseload backlogs, overdue tasks, resolution times, and cross-jurisdiction pattern candidates across divisions.
- **Spatial Clue Triage:** Screen incoming sightings against existing observations on an interactive map to identify physical velocity contradictions or duplicate sightings before deploying search teams.
- **External / Legal Oversight (`READ_ONLY_REVIEWER`):** Inspect cases, timelines, leads, and non-restricted evidence without mutation rights.

### 1.7 Existing System Limitations (Addressed by TraceGrid)
- Manual logbooks and spreadsheets lack atomic state-transition validation, role-based field clearance (`INTERNAL` / `RESTRICTED` / `CONFIDENTIAL`), and tamper-evident audit trails.
- Naive distance calculators ignore spatial uncertainty radii (e.g., 1,500 m cellular tower error vs. 50 m POS accuracy), causing false contradiction alarms or distorted averages.
- Conventional dashboards often auto-average conflicting sightings into a single erroneous centroid instead of preserving competing hypotheses.

### 1.8 Proposed Solution
TraceGrid implements a TypeScript/Node.js REST API (`Express` + `Prisma` + `PostgreSQL 16`) paired with a `React 18` + `Vite` + `Leaflet` SPA. All operational data is modeled relationally across 14 PostgreSQL tables, guarded by JWT authentication with disk-backed revocation, Zod schema validation, role middleware, and jurisdiction scoping. Spatial, pattern, and recommendation engines operate deterministically on PostgreSQL records and persist explainable rationales without modifying underlying observations.

### 1.9 Unique Features
- **Decoupled Case State vs. Tracing Outcome:** `LOCATED_VERIFICATION_PENDING` keeps a case `OPEN` until physical verification completes; a `DISPROVED` lead never closes its parent case.
- **Uncertainty-Aware Velocity Contradiction Matrix:** Subtracts both observations' `locationUncertaintyMeters` before computing required speed, adds a +20% travel-mode ceiling margin, and distinguishes `DUPLICATE_CANDIDATE`, `NO_CONFLICT_DETECTED`, and `POTENTIAL_VELOCITY_CONTRADICTION`.
- **Non-Destructive Observation Exclusions (`ObservationExclusion`):** Analysts exclude conflicting clues with a documented reason (and can reconsider them) without deleting `LocationObservation` rows.
- **Competing Search-Zone Hypotheses:** Instead of averaging conflicting spatial clusters, `generateSearchZones` persists a primary active GeoJSON hypothesis and up to 3 alternate hypotheses for competing anchors.
- **Human-in-the-Loop Recommendation Queue:** Rule-based coordination alerts convert into `InvestigationTask` records only upon explicit user review and confirmation.
- **Fail-Closed Revocation & CWE-1236 CSV Hygiene:** Corrupted token revocation storage triggers HTTP `503` rather than silently accepting revoked JWTs; CSV cells neutralize leading `=`, `+`, `-`, `@`, `\t`, `\r`.

---

## 2. Technical Architecture

### 2.1 Complete Technology Stack (Verified Locked Versions)

| Layer | Technology | Exact Locked Version (`package-lock.json` / Runtime) | Role |
| --- | --- | --- | --- |
| **Runtime** | Node.js | `v24.18.0` (Dockerfiles use `node:22-alpine`) | Backend & build runtime |
| **Language** | TypeScript | `5.9.3` | Strict static typing across API & Web |
| **Frontend Core** | React / React DOM | `18.3.1` | SPA UI rendering |
| **Routing** | React Router DOM | `6.30.6` | Client-side routing & tab state |
| **Build Tool** | Vite | `6.4.4` (`@vitejs/plugin-react` `4.7.0`) | Bundling, chunk splitting, `/api` proxy |
| **Styling** | Tailwind CSS / PostCSS / Autoprefixer | `3.4.19` / `8.5.31` / `10.6.1` | Dark-themed utility CSS |
| **Maps & Icons** | Leaflet / Lucide React | `1.9.4` / `0.468.0` | Interactive map overlays & UI icons |
| **Backend Framework** | Express | `4.22.3` | REST API routing & middleware |
| **ORM & Database** | Prisma / `@prisma/client` / PostgreSQL | `6.19.3` / `6.19.3` / `16.16` (Docker: `postgres:16-alpine`) | Relational persistence & migrations |
| **Validation** | Zod | `3.25.76` | Env, query, param, and body validation |
| **Security & Auth** | `jsonwebtoken`, `bcryptjs`, `helmet`, `cors` | `9.0.3`, `2.4.3`, `8.3.0`, `2.8.6` | JWT auth, password hashing, headers, CORS |
| **File Uploads** | Multer | `2.4.0` | In-memory multipart upload (`10 MB` cap) |
| **Config & Tooling** | `dotenv`, `tsx` | `16.6.1`, `4.23.15` | `.env` loading, TypeScript execution |
| **Reverse Proxy (Staging)** | Nginx (`nginxinc/nginx-unprivileged:alpine`) | Alpine image (`apps/web/nginx.conf`) | Static SPA serving & `/api/` proxy |

### 2.2 Frontend Architecture (`apps/web`)
- **Entry & Routing (`apps/web/src/main.tsx`, `apps/web/src/app/App.tsx`):**
  - `BrowserRouter` wraps `AuthProvider` and `AppContent`.
  - Unauthenticated users (or initial load failure on `/v1/auth/me`) render `<LoginPage />` directly without a separate `/login` URL.
  - Authenticated layout wraps `<Navbar />`, `<main key={user.id}>` (re-mounts cleanly on demo persona switch), and `<Suspense fallback={<RouteLoadingFallback />}>` for lazy-loaded code-split routes:
    - `/` & `/cases` → `CaseRegister`
    - `/cases/:id` → `CaseWorkspace`
    - `/operations`, `/patterns`, `/reports` → `OperationsHub` (with `initialTab` = `"dashboard"`, `"patterns"`, `"reports"`)
    - `*` → redirects to `/`
- **State & Permissions (`apps/web/src/app/AuthContext.tsx`):**
  - Restores session on mount via `GET /api/v1/auth/me` using `localStorage.getItem('tracegrid_token')`.
  - Exposes 14 boolean capability flags (`canManageState`, `canLodgeCase`, `canEditMetadata`, `canAssign`, `canCalculateHypothesis`, `canLodgeLead`, `canManageLeads`, `canCreateTask`, `canManageTasks`, `canLogEvidence`, `canManageEvidence`, `canUploadAttachment`, `canViewAuditLogs`, `canViewConfidential`) plus `switchRole(email)` for staging/demo persona switching.
- **Typed API Client (`apps/web/src/lib/api.ts`):**
  - `API_BASE` defaults to `/api` (routed by Vite dev proxy or Nginx to `http://localhost:5000/api`).
  - `apiRequest<T>()` injects `Authorization: Bearer <token>`, parses `{ success, data, meta }` or `{ status, data }` envelopes, and triggers `onUnauthorizedCallback` on `401` (except direct `fetch()` helpers `uploadAttachment`, `downloadAttachment`, and `downloadOperationalReportCsv`).
- **Build & Code Splitting (`apps/web/vite.config.ts`):**
  - Splits `vendor-react`, `vendor-leaflet`, and `vendor-icons` into manual chunks (`chunkSizeWarningLimit: 500`); proxies `/api` to `http://localhost:5000`.

### 2.3 Backend Architecture (`apps/api`)
- **Layered Modular Monolith:**
  - `server.ts` → verifies `prisma.$connect()` (logs fatal error; exits with code `1` only in `staging`/`production`), starts HTTP listener on `PORT` (`5000`), registers `SIGTERM`/`SIGINT` graceful shutdown (10 s timeout).
  - `app.ts` → wires global middleware (`requestIdMiddleware`, `trust proxy`, `helmet()`, `cors()`, `express.json({ limit: '1mb' })`, `express.urlencoded({ limit: '1mb' })`), mounts `/api` health routes and `/api/v1/*` domain routers, then attaches 404 `NotFoundError` and centralized `errorHandler`.
  - **Module Pattern (`modules/<domain>/`):** Each feature module follows `*.routes.ts` (auth/RBAC middleware) → `*.controller.ts` (Zod validation + HTTP response envelope) → `*.dto.ts` / `*.schema.ts` (Zod schemas) → `*.service.ts` (jurisdiction scoping, invariants, Prisma transactions, audit/event logging) + optional `*.util.ts` (pure deterministic algorithms).

### 2.4 Database Architecture & Prisma Schema
- **ORM & Database:** PostgreSQL 16 accessed via Prisma (`apps/api/prisma/schema.prisma`), with two SQL migrations in `apps/api/prisma/migrations/`.
- **Entities:** **14 relational models** and **13 enums** (note: `README.md` and `docs/CHECKPOINTS.md` mention 13 models from Checkpoint 1 before `ObservationExclusion` was added in Checkpoint 5A).
- **Singleton & Transactions:** Services import `prisma` from `apps/api/src/database/prisma.ts` and wrap multi-table mutations (creating leads + observations + events + audit logs; state transitions; attachment persistence) in `prisma.$transaction(...)`. *(Note: `server.ts` creates a separate `new PrismaClient()` for startup connectivity/shutdown.)*

### 2.5 Important Folders and Files

```text
tracegrid/
├── .env.example / .env              # Root env config (PORT, DATABASE_URL, JWT_SECRET, STORAGE_*)
├── package.json                     # npm workspaces ("apps/*"), dev/build/db/test scripts
├── docker-compose.yml               # Local PostgreSQL 16 (127.0.0.1:5432)
├── docker-compose.staging.yml       # Full 3-container staging stack (5433 / 5000 / 8080)
├── start-tracegrid.ps1 / .bat       # Local Windows launcher (portable PG16 + API + Web)
├── stop-tracegrid.ps1               # Stops local Web, API, and portable PG16
├── apps/
│   ├── api/
│   │   ├── Dockerfile               # Multi-stage Node 22 Alpine, non-root `node`, dumb-init
│   │   ├── prisma/
│   │   │   ├── schema.prisma        # 14 models, 13 enums
│   │   │   ├── migrations/          # 20261020105933_init_tracegrid_schema, 20261020165322_add_observation_exclusions
│   │   │   └── seed.ts              # Deterministic synthetic dataset seeder
│   │   └── src/
│   │       ├── app.ts / server.ts   # Express app factory & lifecycle runner
│   │       ├── config/env.ts        # Zod env parser & staging/prod JWT guard
│   │       ├── database/prisma.ts   # PrismaClient singleton
│   │       ├── middleware/          # auth.ts, errorHandler.ts, rateLimiter.ts, requestId.ts
│   │       ├── utils/               # errors.ts, logger.ts
│   │       └── modules/
│   │           ├── health/          # /api/health & /health
│   │           ├── auth/            # login, logout, me, TokenRevocationStore
│   │           ├── jurisdictions/   # public active jurisdictions list
│   │           ├── cases/           # register, CRUD, state transitions, reopen, assign, outcome, search-radius
│   │           ├── leads/           # leads CRUD, assign, verification outcome, observation sync
│   │           ├── tasks/           # tasks CRUD, assign, complete, cancel, overdue enrichment
│   │           ├── evidence/        # evidence CRUD, multer upload, magic bytes, SHA-256, storage/storage.provider.ts
│   │           ├── geospatial/      # contradictions, search-zones, exclusions, reconsiderations, recommendations
│   │           ├── patterns/        # cross-case pattern analysis & review recording
│   │           ├── analytics/       # caseload, trends, tasks, patterns backlog, JSON/CSV operational reports
│   │           └── audit/           # case events & supervisory audit logs
│   └── web/
│       ├── Dockerfile / nginx.conf  # Multi-stage Vite build + unprivileged Nginx (:8080)
│       ├── vite.config.ts           # Proxy /api -> :5000, vendor chunking
│       └── src/
│           ├── app/                 # App.tsx (routes), AuthContext.tsx (RBAC & demo accounts)
│           ├── components/          # Navbar.tsx, RouteLoadingFallback.tsx
│           ├── lib/api.ts           # Typed HTTP client & blob download helpers
│           └── features/
│               ├── auth/            # LoginPage.tsx
│               ├── cases/           # CaseRegister.tsx, CaseWorkspace.tsx
│               ├── leads/           # LeadsLedger.tsx + Lodgement/Detail/Assign/Outcome modals
│               ├── tasks/           # TasksQueue.tsx + Create/Assign/Complete/Cancel modals
│               ├── evidence/        # EvidenceCatalogue.tsx + Register/Detail modals, helpers
│               ├── mapping/         # CaseMapCanvas.tsx, ContradictionDetailModal, ObservationExclusionModal
│               ├── coordination/    # RecommendationDrawer.tsx, AcceptRecommendationModal.tsx
│               ├── timeline/        # CaseActivityTimeline.tsx, SupervisoryAuditTrail.tsx
│               └── analytics/       # OperationsHub, OperationsDashboard, PatternReviewQueue, PatternDetailModal, OperationalReports
├── docs/                            # ARCHITECTURE.md, API_CONTRACTS.md, DATA_MODEL.md, SECURITY.md, OPERATIONS.md, DEPLOYMENT.md, CHECKPOINTS.md
└── scripts/                         # 19 scripts: verify-health.js, verify-database.ts, verify-backup-restore.ts, verify-staging-e2e.ts, test-api.ts, test-auth-gate-and-jurisdiction.ts, test-checkpoint3b..7c.ts, backup-database.ps1/.sh
```

### 2.6 End-to-End Data Flow
1. **Browser Action (`apps/web`):** User interacts with React UI (e.g., submits login, lodges a lead, calculates search zone, downloads CSV).
2. **Client Proxy (`lib/api.ts` → Vite/Nginx):** Request goes to `/api/v1/...` with `Authorization: Bearer <JWT>`.
3. **Express Pipeline (`app.ts`):**
   - `requestIdMiddleware` attaches `X-Request-Id`.
   - `helmet` & `cors` enforce headers/origins; `express.json` caps payloads at `1 MB`.
   - `authenticate` checks `tokenRevocationStore.isRevoked(token)` → `jwt.verify()` → populates `req.user`.
   - `requireRole(...)` validates role authorization.
4. **Controller & Validation:** Controller parses params/query/body via Zod (`ValidationError` `400` on failure).
5. **Service & Database (`*.service.ts` → `PrismaClient` → PostgreSQL):**
   - Verifies jurisdiction ownership (`actorUser.jurisdictionId === case.jurisdictionId` unless `SYSTEM_ADMIN`).
   - Enforces domain invariants (e.g., open tasks block `CLOSED`; disproved lead keeps case `OPEN`; `CONFIDENTIAL` evidence requires `SUPERVISOR`/`SYSTEM_ADMIN`).
   - Runs pure analytical utilities (`geospatial.util.ts`, `pattern.util.ts`, `analytics.util.ts`) or executes atomic `prisma.$transaction` updates creating `CaseEvent` and `AuditLog` entries.
6. **Response & UI Sync:** Returns JSON (`{ success: true, data, meta? }` or `{ status: 'success', data }` for geospatial routes) or binary stream (`attachment`/`text/csv`); React updates state and refreshes workspace data.

### 2.7 Complete REST API Endpoints

#### Root, Health & Reference
| Method | Path | Auth / Roles | Purpose |
| --- | --- | --- | --- |
| `GET` | `/` | Public | Service metadata & endpoint directory |
| `GET` | `/api/health`, `/health` | Public | Process uptime, memory, `tokenRevocation` store health (`503` if corrupted) |
| `GET` | `/api/v1/jurisdictions` | Public | Active jurisdictions ordered by `name` |

#### Authentication (`/api/v1/auth`)
| Method | Path | Auth / Roles | Purpose |
| --- | --- | --- | --- |
| `POST` | `/api/v1/auth/login` | `loginRateLimiter` | Verify email/bcrypt password, issue 8 h JWT |
| `POST` | `/api/v1/auth/logout` | Authenticated | Revoke current JWT in `TokenRevocationStore`, log `USER_LOGOUT` |
| `GET` | `/api/v1/auth/me` | Authenticated | Return active user profile & jurisdiction |

#### Cases (`/api/v1/cases`) — all require `authenticate`
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases` | All | Paginated/filtered/sorted case list with `overdueTasksCount` |
| `POST` | `/api/v1/cases` | `DATA_CLERK`, `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Create `PersonProfile` + `InvestigationCase` (`REPORTED`) |
| `GET` | `/api/v1/cases/:id` | All | Full workspace payload (profile, tasks, leads, evidence, observations, hypotheses, events) |
| `PATCH` | `/api/v1/cases/:id` | `CASE_OFFICER` (must be actively assigned), `SUPERVISOR`, `SYSTEM_ADMIN` | Update `priority`, `incidentSummary`, `missingSince` |
| `POST` | `/api/v1/cases/:id/transition-state` | `SUPERVISOR`, `SYSTEM_ADMIN` | Transition `REPORTED` / `UNDER_REVIEW` / `OPEN` / `CLOSED` |
| `POST` | `/api/v1/cases/:id/reopen` | `SUPERVISOR`, `SYSTEM_ADMIN` | Reopen `CLOSED` case to `OPEN` |
| `POST` | `/api/v1/cases/:id/assignments` | `SUPERVISOR`, `SYSTEM_ADMIN` | Assign/transfer case officer (deactivates previous same-role assignment) |
| `GET` | `/api/v1/cases/:id/eligible-assignees` | All | Active `CASE_OFFICER`/`SUPERVISOR` users in case jurisdiction (or global) |
| `POST` | `/api/v1/cases/:id/update-outcome` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Update `tracingOutcome` + notes |
| `POST` | `/api/v1/cases/:id/search-radius` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Legacy single-hypothesis search radius calculation (used by UI calculator) |

#### Leads (`/api/v1/cases/:caseId/leads` & `/api/v1/leads`)
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases/:caseId/leads` | All | Paginated/filtered leads for a case |
| `POST` | `/api/v1/cases/:caseId/leads` | `DATA_CLERK`, `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Register lead (+ auto-create `LocationObservation` if lat/lng provided) |
| `GET` | `/api/v1/leads/:id` | All | Lead detail with case, assignee, linked tasks/evidence/observations |
| `PATCH` | `/api/v1/leads/:id` | `DATA_CLERK`, `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Edit `narrative`, `sourceContact`, `locationDescription`, `findings` |
| `POST` | `/api/v1/leads/:id/assignments` | `SUPERVISOR`, `SYSTEM_ADMIN` | Assign lead to officer (`NEW` → `ASSIGNED`) |
| `POST` | `/api/v1/leads/:id/verification-outcome` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Record verification outcome (`VERIFIED`, `DISPROVED`, `DUPLICATE`, etc.) |

#### Tasks (`/api/v1/cases/:caseId/tasks` & `/api/v1/tasks`)
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases/:caseId/tasks` | All | Paginated/filtered tasks with dynamic `isOverdue` flag |
| `POST` | `/api/v1/cases/:caseId/tasks` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Create `PENDING` task |
| `GET` | `/api/v1/tasks/:id` | All | Single task detail |
| `PATCH` | `/api/v1/tasks/:id` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Update non-terminal task metadata |
| `POST` | `/api/v1/tasks/:id/assignments` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Assign task (`PENDING` → `IN_PROGRESS`) |
| `POST` | `/api/v1/tasks/:id/complete` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Mark task `COMPLETED` with `outcomeNotes` |
| `POST` | `/api/v1/tasks/:id/cancel` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Mark task `CANCELLED` with `reason` |

#### Evidence & Attachments (`/api/v1/cases/:caseId/evidence`, `/api/v1/evidence`, `/api/v1/attachments`)
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases/:caseId/evidence` | All (clearance-filtered) | Paginated evidence catalog |
| `POST` | `/api/v1/cases/:caseId/evidence` | `DATA_CLERK`, `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` (+ clearance) | Register evidence item |
| `GET` | `/api/v1/evidence/:id` | All (+ clearance) | Evidence detail + attachments |
| `PATCH` | `/api/v1/evidence/:id` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` (+ clearance) | Update metadata/verification/classification |
| `POST` | `/api/v1/evidence/:id/attachments` | `DATA_CLERK`, `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` (+ clearance) | Upload multipart `file` (≤10 MB), compute SHA-256, save privately |
| `GET` | `/api/v1/attachments/:id` | All (+ clearance) | Retrieve attachment metadata |
| `GET` | `/api/v1/attachments/:id/download` | All (+ clearance) | Stream binary file with `AUDIT_LOG` `ATTACHMENT_DOWNLOADED` |

#### Geospatial & Coordination (`/api/v1/cases/:caseId/*`)
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases/:caseId/contradictions` | All | Pairwise + sequential contradiction analysis |
| `POST` | `/api/v1/cases/:caseId/search-zones` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Generate primary + up to 3 competing anchor hypotheses |
| `POST` | `/api/v1/cases/:caseId/search-radius` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Alias to `/search-zones` |
| `GET` | `/api/v1/cases/:caseId/hypotheses` | All | List persisted `SearchZoneHypothesis` rows |
| `POST` | `/api/v1/cases/:caseId/observations/:observationId/exclusions` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Non-destructively exclude observation |
| `POST` | `/api/v1/cases/:caseId/observations/:observationId/reconsiderations` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Restore excluded observation (`isActive: false`) |
| `GET` | `/api/v1/cases/:caseId/recommendations` | All | Compute rule-based coordination task recommendations |
| `POST` | `/api/v1/cases/:caseId/recommendations/accept` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Convert recommendation into `InvestigationTask` + audit |

#### Cross-Case Patterns, Analytics & Audit
| Method | Path | Roles Allowed | Purpose |
| --- | --- | --- | --- |
| `GET` | `/api/v1/cases/:caseId/patterns` | All | Analyze spatial/temporal/descriptor patterns against ≤60 peer cases |
| `POST` | `/api/v1/cases/:caseId/patterns/analyze` | All | Same as `GET` with JSON body parameters |
| `GET` | `/api/v1/cases/:caseId/patterns/:patternId` | All | Retrieve single pattern candidate (`25 km / 720 h` scan) |
| `POST` | `/api/v1/cases/:caseId/patterns/:patternId/review` | `CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN` | Record human review decision in `AuditLog` + `CaseEvent` |
| `GET` | `/api/v1/analytics/caseload` | All (jurisdiction-scoped) | Case counts by state, priority, outcome, jurisdiction |
| `GET` | `/api/v1/analytics/trends` | All (jurisdiction-scoped) | Bucketed (`day`/`week`/`month`) activity & resolution mean/median |
| `GET` | `/api/v1/analytics/tasks` | All (jurisdiction-scoped) | Task backlog, overdue, assignee workload, completion mean/median |
| `GET` | `/api/v1/analytics/patterns` | All (jurisdiction-scoped) | Cross-case pattern backlog & review queue items |
| `GET` | `/api/v1/analytics/reports/operational` | All (jurisdiction-scoped) | Consolidated operational report (`format=json` or `format=csv`) |
| `GET` | `/api/v1/cases/:caseId/events` | All | Up to 100 timeline `CaseEvent` records |
| `GET` | `/api/v1/cases/:caseId/audit-logs` | `SUPERVISOR`, `SYSTEM_ADMIN` | Up to 100 supervisory `AuditLog` records (`previousStateJson`/`newStateJson`) |

### 2.8 External Libraries and Services
- **OpenStreetMap Raster Tile Server (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`):** Only external runtime network service (used client-side by Leaflet in `CaseMapCanvas.tsx`). Configurable via `VITE_MAP_TILE_URL` and `VITE_MAP_ATTRIBUTION`. All other functionality runs 100% locally.
- **Core Libraries:** `@prisma/client`, `express`, `zod`, `helmet`, `cors`, `jsonwebtoken`, `bcryptjs`, `multer`, `react`, `react-router-dom`, `leaflet`, `lucide-react`, `tailwindcss`. *(Note: `clsx` and `tailwind-merge` are listed in `apps/web/package.json` but unused in `src/`.)*

---

## 3. Detailed Feature Explanations

### 3.1 Authentication and Authorization
- **What it does:** Authenticates investigators via email/password, issues 8-hour signed JWTs (`jwtid` UUIDv4), persists session tokens in `localStorage` (`tracegrid_token`), and enforces server-side logout revocation.
- **How it works internally:** `AuthService.login` verifies `user.isActive` and `bcrypt.compare(password, user.passwordHash)`, updates `lastLoginAt`, and signs `{ sub, email, role, jurisdictionId }`. Every protected request passes through `authenticate` (`middleware/auth.ts`), which checks `tokenRevocationStore.isRevoked(token)` before `jwt.verify()`. `POST /auth/logout` decodes token `exp` (defaulting to +24 h if absent), writes to `TokenRevocationStore` (in-memory `Map` atomically flushed to `storage/revoked_tokens.json` via `.tmp` + `renameSync`), and logs `USER_LOGOUT`. On the frontend, `AuthContext` checks `/auth/me` on boot and redirects to `<LoginPage />` if unauthenticated.
- **Source files:** `apps/api/src/modules/auth/*`, `apps/api/src/middleware/auth.ts`, `apps/api/src/middleware/rateLimiter.ts`, `apps/web/src/app/AuthContext.tsx`, `apps/web/src/features/auth/LoginPage.tsx`, `apps/web/src/lib/api.ts`.
- **Practical significance:** Prevents stolen or logged-out tokens from remaining usable for their remaining 8-hour TTL and brute-forces against login endpoints.

### 3.2 Role-Based Access Control (RBAC)
- **What it does:** Differentiates permissions across 5 roles on both backend (`requireRole`) and frontend (`AuthContext` capability flags).
- **Role Matrix:**
  - `SYSTEM_ADMIN`: Global jurisdiction bypass + all case/lead/task/evidence/audit/analytics actions.
  - `SUPERVISOR`: Jurisdiction-scoped; full operational rights + `transition-state`, `reopen`, case/lead `assignments`, `audit-logs`, `CONFIDENTIAL` evidence clearance.
  - `CASE_OFFICER`: Jurisdiction-scoped; create/edit assigned case metadata (`PATCH /cases/:id` checks active `CaseAssignment`), update outcome, manage leads/tasks/evidence (`INTERNAL` + `RESTRICTED`), run geospatial/pattern analyses & accept recommendations; **cannot** transition case state, reopen cases, reassign cases/leads, view `audit-logs`, or access `CONFIDENTIAL` evidence.
  - `DATA_CLERK`: Jurisdiction-scoped; intake-focused (`createCase`, `createLead`/`updateLeadMetadata`, `createEvidence`/`uploadAttachment`); cannot manage tasks, verify leads, run search-zone calculations, or view `CONFIDENTIAL` evidence.
  - `READ_ONLY_REVIEWER`: Read-only across cases, leads, tasks, `INTERNAL` evidence, timelines, analytics, and reports; blocked from all mutations, `RESTRICTED`/`CONFIDENTIAL` evidence, and `audit-logs`.
- **Source files:** `apps/api/src/middleware/auth.ts`, `apps/api/src/modules/*/*.routes.ts`, `apps/web/src/app/AuthContext.tsx`, `apps/web/src/components/Navbar.tsx`.

### 3.3 Jurisdiction-Based Access Control
- **What it does:** Prevents cross-division data leakage (IDOR) by confining non-admin users to cases belonging to their `jurisdictionId`.
- **How it works internally:** `enforceJurisdictionScope` and service-layer `where` clauses verify `actorUser.jurisdictionId === case.jurisdictionId` for single-record reads/mutations and filter list/analytics/pattern queries at the PostgreSQL `WHERE` level (`pre-query scoping`). Cross-jurisdiction access returns `403 ForbiddenError`.
- **Source files:** `apps/api/src/middleware/auth.ts`, `case.service.ts`, `lead.service.ts`, `task.service.ts`, `evidence.service.ts`, `geospatial.service.ts`, `pattern.service.ts`, `analytics.service.ts`.

### 3.4 Case Registration and Management
- **What it does:** Registers missing-person profiles (`PersonProfile`) paired with `InvestigationCase` records, searches/filters the case register, edits metadata, and manages officer assignments and lifecycle states.
- **How it works internally:** `CaseService.createCase` generates unique `CAS-YYYY-NNNN` and `SYN-PER-NNNN` identifiers inside a transaction, creates the case in `REPORTED` / `NOT_TRACED`, auto-assigns `CASE_OFFICER` creators as `PRIMARY_OFFICER`, and writes `CASE_CREATED` event + audit records. `assignCase` deactivates any prior active assignment of the same `assignmentRole` and logs `OFFICER_ASSIGNED`. `transitionState` enforces the state graph and blocks `CLOSED` if any `PENDING` or `IN_PROGRESS` tasks exist (`409 ConflictError`). `reopenCase` restores `CLOSED` → `OPEN` (`closedAt = null`).
- **Source files:** `apps/api/src/modules/cases/*`, `apps/web/src/features/cases/CaseRegister.tsx`, `apps/web/src/features/cases/CaseWorkspace.tsx`.

### 3.5 Operations Dashboard (`OperationsHub` — Dashboard Tab)
- **What it does:** Displays live KPI cards, lifecycle state distribution bar, priority breakdown, task backlog/completion latency metrics, assignee workload table, and bucketed activity trends (`7D`/`30D`/`90D` by `Day`/`Week`/`Month`).
- **How it works internally:** Frontend concurrently fetches `/analytics/caseload`, `/analytics/trends`, `/analytics/tasks`, and `/analytics/patterns` scoped to user jurisdiction (or selectable for `SYSTEM_ADMIN`). Backend uses Prisma `groupBy`, `count`, and timestamp math (`calculateMean`, `calculateMedian`).
- **Source files:** `apps/api/src/modules/analytics/*`, `apps/web/src/features/analytics/OperationsHub.tsx`, `OperationsDashboard.tsx`.

### 3.6 Pattern Queue and Pattern Detection
- **What it does:** Identifies candidate associations across cases (spatial proximity, temporal overlap, recurring time-of-day windows, and shared non-generic landmark descriptors) and tracks human review decisions.
- **How it works internally:** `PatternService.analyzeCasePatterns` queries up to 60 peer cases in scope, ignores disproved leads and actively excluded observations, runs pairwise comparison via `pattern.util.ts`, computes deterministic SHA-256 `PAT-*` IDs, ranks priority (`HIGH`/`MEDIUM`/`LOW`), and overlays review history from `AuditLog` (`CROSS_CASE_PATTERN_REVIEWED`). Analysts inspect matches in `PatternReviewQueue` / `PatternDetailModal` and record `RELEVANT_FOR_FOLLOWUP`, `UNDER_REVIEW`, or `NOT_RELEVANT` with rationale.
- **Source files:** `apps/api/src/modules/patterns/*`, `apps/web/src/features/analytics/PatternReviewQueue.tsx`, `PatternDetailModal.tsx`.

### 3.7 Leads and Sightings
- **What it does:** Manages field tips, witness statements, patrol sightings, CCTV reviews, and synthetic telco/financial leads (`LED-YYYY-NNNN` in API; `LEAD-YYYY-NNNN` in seed).
- **How it works internally:** Creating a lead with `latitude` & `longitude` automatically creates a linked `LocationObservation` (`WITNESS_SIGHTING`) inside the same transaction. Verification outcomes (`VERIFIED`, `DISPROVED`, `INCONCLUSIVE`, `DUPLICATE`) sync to linked observations. Reopening a terminal lead requires `SUPERVISOR` or `SYSTEM_ADMIN` and targets `UNDER_REVIEW`. A `DISPROVED` lead explicitly never closes its parent case.
- **Source files:** `apps/api/src/modules/leads/*`, `apps/web/src/features/leads/*`.

### 3.8 Geospatial Clue Chain & Contradiction Analysis
- **What it does:** Visualizes chronological observations with uncertainty circles on a Leaflet map, highlights dashed indigo clue sequences and dashed rose velocity-contradiction vectors, and allows non-destructive observation exclusion/reconsideration.
- **How it works internally:** `GET /cases/:id/contradictions` calls `evaluateAllCaseObservations` to filter out actively excluded observations, sort chronologically, evaluate sequential and all-pairs matrices, and flag duplicates or velocity conflicts. `POST .../exclusions` writes `ObservationExclusion` (`isActive: true`) while preserving the `LocationObservation`. *(Note: `CaseMapCanvas.tsx` currently passes `null`/`undefined` for `activeExclusion` into `ObservationExclusionModal`, so the UI Reconsider button path is unreachable from the frontend despite working on the backend API.)*
- **Source files:** `apps/api/src/modules/geospatial/geospatial.util.ts`, `geospatial.service.ts`, `apps/web/src/features/mapping/CaseMapCanvas.tsx`, `ContradictionDetailModal.tsx`, `ObservationExclusionModal.tsx`.

### 3.9 Search Radius / Search Zone Calculator
- **What it does:** Estimates candidate circular search-zone GeoJSON polygons centered on a chosen anchor observation given elapsed time and travel mode (`PEDESTRIAN` 4.5 km/h, `TRANSIT` 25 km/h, `VEHICULAR` 45 km/h, or custom speed).
- **How it works internally:** Computes radius `min(round(elapsedHours * maxSpeedKmh * 1000 + uncertaintyMeters), 150000)` m, generates a 36-vertex spherical polygon (`generateCirclePolygon`), deactivates prior active `SearchZoneHypothesis` records, saves the new primary hypothesis, and (on `/search-zones`) creates up to 3 inactive alternate hypotheses for competing anchors. Frontend `CaseMapCanvas` calls `/search-radius` (an alias to `generateSearchZones`), persists the hypothesis, and lets users switch between hypotheses in a dropdown.
- **Source files:** `apps/api/src/modules/geospatial/geospatial.service.ts`, `cases/case.service.ts`, `apps/web/src/features/mapping/CaseMapCanvas.tsx`.

### 3.10 Investigation Recommendations
- **What it does:** Surfaces prioritized next-step action suggestions (unassigned new leads, velocity contradictions, stale leads >48 h, uncanvassed search zones) inside a slide-over `RecommendationDrawer` and converts accepted suggestions into `InvestigationTask`s.
- **How it works internally:** `RecommendationService.generateCaseRecommendations` runs 4 deterministic rules (`recommendation.service.ts`) and returns items tagged `humanReviewRequired: true`. Accepting via `AcceptRecommendationModal` calls `POST .../recommendations/accept`, which invokes `TaskService.createTask` and logs `TASK_RECOMMENDATION_ACCEPTED`.
- **Source files:** `apps/api/src/modules/geospatial/recommendation.service.ts`, `apps/web/src/features/coordination/RecommendationDrawer.tsx`, `AcceptRecommendationModal.tsx`.

### 3.11 Tasks and Action Items
- **What it does:** Tracks investigative assignments (`TSK-YYYY-NNNN`), due dates, dynamic overdue flags, completion notes, and cancellations.
- **How it works internally:** `enrichTaskWithOverdue` dynamically computes `isOverdue` when `now > dueDate` and status is `PENDING` or `IN_PROGRESS`. Assigning a `PENDING` task transitions it to `IN_PROGRESS`. Completing requires ≥5-char `outcomeNotes`; cancelling requires ≥5-char `reason`. Open tasks block parent case closure.
- **Source files:** `apps/api/src/modules/tasks/*`, `apps/web/src/features/tasks/*`.

### 3.12 Evidence and Attachments
- **What it does:** Catalogs physical/digital evidence (`EVD-YYYY-NNNN`) with provenance, verification state, 3-tier access classification (`INTERNAL`, `RESTRICTED`, `CONFIDENTIAL`), and private binary attachments (≤10 MB).
- **How it works internally:** Multer buffers uploads in memory; `EvidenceService.validateFile` checks allowed extensions, verifies magic bytes for JPEG/PNG/PDF/WebP and null-byte absence for text/JSON/CSV, and computes `SHA-256`. `LocalStorageProvider` stores files under `STORAGE_LOCAL_PATH` keyed by opaque UUIDv4 (`storageKey`) with path-traversal guards. Downloads stream through `GET /v1/attachments/:id/download` only after role, jurisdiction, and classification clearance checks, writing an `ATTACHMENT_DOWNLOADED` audit record.
- **Source files:** `apps/api/src/modules/evidence/*`, `apps/web/src/features/evidence/*`.

### 3.13 Activity Logs and Auditing
- **What it does:** Separates general case timeline milestones (`CaseEvent`, visible to all authenticated users in scope) from sensitive state-diff audit records (`AuditLog`, restricted to `SUPERVISOR` and `SYSTEM_ADMIN`).
- **How it works internally:** Domain mutations append `CaseEvent` rows (10 `EventType` values) and `AuditLog` rows (capturing `actorUserId`, `action`, `entityType`, `entityId`, `previousStateJson`, `newStateJson`, `reason`, and `ipAddress`/`userAgent` on logout). `SupervisoryAuditTrail.tsx` renders expandable JSON diffs.
- **Source files:** `apps/api/src/modules/audit/*`, `apps/web/src/features/timeline/CaseActivityTimeline.tsx`, `SupervisoryAuditTrail.tsx`.

### 3.14 Reports and CSV Exports
- **What it does:** Generates consolidated operational reports over configurable windows (`7`–`365` days) for on-screen JSON preview and downloadable RFC-4180 CSV export.
- **How it works internally:** `AnalyticsService.getOperationalReport` aggregates caseload, task backlog, and pattern backlog. `serializeReportToCsv` formats sections using `sanitizeCsvCell`, which prefixes cells starting with `=`, `+`, `-`, `@`, `\t`, or `\r` with `'` (`CWE-1236` mitigation).
- **Source files:** `apps/api/src/modules/analytics/analytics.util.ts`, `analytics.service.ts`, `apps/web/src/features/analytics/OperationalReports.tsx`.

### 3.15 Case Outcome Management
- **What it does:** Independently tracks physical tracing status (`NOT_TRACED`, `LOCATION_REPORTED`, `LOCATED_VERIFICATION_PENDING`, `TRACED_VERIFIED`, `OTHER_OUTCOME`) with mandatory rationale notes, decoupled from administrative `CaseState`.
- **How it works internally:** `POST /cases/:id/update-outcome` (`CASE_OFFICER`, `SUPERVISOR`, `SYSTEM_ADMIN`) updates `tracingOutcome` and `lastActivityAt`, logging `OUTCOME_UPDATED` in both `CaseEvent` and `AuditLog`.
- **Source files:** `apps/api/src/modules/cases/case.service.ts`, `apps/web/src/features/cases/CaseWorkspace.tsx`.

---

## 4. Algorithms and Technical Logic

### 4.1 Geospatial Distance & Spherical Search Polygon (`geospatial.util.ts`)
- **Earth Radius Constant:** $R = 6{,}371{,}008.8\text{ m}$ (`EARTH_RADIUS_METERS`).
- **Haversine Great-Circle Distance (`calculateHaversineDistance`):**
  $$a = \sin^2\left(\frac{\Delta\phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta\lambda}{2}\right)$$
  $$d_{\text{raw}} = R \cdot 2\operatorname{atan2}(\sqrt{a}, \sqrt{1-a})$$
- **Spherical Destination Circle Polygon (`generateCirclePolygon`, $N = 36$ steps):**
  Given center $(\phi, \lambda)$, radius $r$, angular distance $\delta = r / R$, and bearing $\theta_i = \frac{2\pi i}{36}$:
  $$\phi_i = \arcsin\big(\sin\phi\cos\delta + \cos\phi\sin\delta\cos\theta_i\big)$$
  $$\lambda_i = \lambda + \operatorname{atan2}\big(\sin\theta_i\sin\delta\cos\phi,\; \cos\delta - \sin\phi\sin\phi_i\big)$$
  Coordinates are stored as GeoJSON `[longitude, latitude]` with `coordinates[0]` repeated at index `36` to close the polygon ring.

### 4.2 Uncertainty-Aware Velocity Contradiction Screening (`geospatial.util.ts:161–345`)
**Travel Profiles:**
- `PEDESTRIAN`: `defaultSpeedKmh = 4.5` (`plausibleMaxSpeedKmh: 12.0` defined but unused)
- `TRANSIT`: `defaultSpeedKmh = 25.0` (`plausibleMaxSpeedKmh: 80.0` defined but unused)
- `VEHICULAR`: `defaultSpeedKmh = 45.0` (`plausibleMaxSpeedKmh: 120.0` defined but unused)

**Pairwise Evaluation (`evaluateObservationPair`):**
1. **Quality Checks:** Missing coords/timestamp → `INSUFFICIENT_INFORMATION`. Out-of-bounds coords (`lat ∉ [-90, 90]`, `lng ∉ [-180, 180]`) or UTC year `∉ [1990, 2100]` → `INVALID_OBSERVATION`.
2. **Duplicate Candidate Check:** If $d_{\text{raw}} \le 15.0\text{ m}$ and $\Delta t_{\text{min}} \le 2.0\text{ min}$ → `DUPLICATE_CANDIDATE` (`isContradictory = false`).
3. **Uncertainty Subtraction:** With default uncertainty $u = 100.0\text{ m}$ (`0.1 km`) when null:
   $$d_{\min} = \max\Big(0,\; d_{\text{raw,km}} - \frac{u_A + u_B}{1000}\Big)$$
   If $d_{\min} = 0$ → `NO_CONFLICT_DETECTED`.
4. **Required Speed & Thresholds:**
   $$\Delta t_{\text{safe}} = \max(\Delta t_{\text{hours}},\; 0.00028) \quad (\approx 1\text{ s floor})$$
   $$v_{\text{req}} = \operatorname{round\_1dp}\left(\frac{d_{\min}}{\Delta t_{\text{safe}}}\right)$$
   $$\text{contradictory} \iff \big(v_{\text{req}} > 1.2 \cdot v_{\max}\big) \;\lor\; \big(\Delta t_{\text{min}} \le 2.0 \land d_{\min} > 0.5\text{ km}\big)$$
   If true → `POTENTIAL_VELOCITY_CONTRADICTION`; otherwise → `NO_CONFLICT_DETECTED`.

### 4.3 Search Radius Estimation & Competing Anchors (`geospatial.service.ts:84–400`)
- **Primary Candidate Radius:**
  $$\Delta t_{\text{elapsed}} = \max\left(\frac{t_{\text{analysis}} - t_{\text{anchor}}}{3{,}600{,}000},\; 0\right)$$
  $$R_{\text{candidate}} = \min\big(\operatorname{round}(\Delta t_{\text{elapsed}} \cdot v_{\max} \cdot 1000 + u_{\text{anchor}}),\; 150{,}000\big)\text{ m}$$
- **Competing Cluster Hypotheses:** When `generateAlternateHypotheses` is enabled, `evaluateAllCaseObservations` identifies non-excluded observations that trigger `POTENTIAL_VELOCITY_CONTRADICTION` against the primary anchor. Up to **3** competing anchors (`competingAnchors.slice(0, 3)`) receive independent `SearchZoneHypothesis` records (`isActive: false`) computed around their own coordinates/timestamps rather than averaging conflicting coordinates.

### 4.4 Cross-Case Pattern Detection & Priority Ranking (`pattern.util.ts`, `pattern.service.ts`)
Evaluates target case against up to **60** peer cases (same jurisdiction unless `SYSTEM_ADMIN`), excluding `DISPROVED` leads and actively excluded observations:
1. **Signal 1 — Spatial Proximity:** $d_{\text{eff}} = \max(0, d_{\text{raw}} - (u_1 + u_2))$ in km (2 d.p.); matches if $d_{\text{eff}} \le \text{maxDistanceKm}$ (default `5.0`, bounds `[0.1, 25.0]`).
2. **Signal 2 — Temporal Overlap & Time-of-Day:** Matches if $\Delta t_{\text{hours}} \le \text{maxTimeDeltaHours}$ (default `72.0`, bounds `[1.0, 720.0]`). Also detects recurring time-of-day (`|h_A - h_B| <= 2` or `>= 22` UTC): `MORNING_COMMUTE_WINDOW` (`6..10`), `MIDDAY_ACTIVITY_WINDOW` (`11..15`), `EVENING_TRANSIT_WINDOW` (`16..20`), or `NIGHT_HOURS_WINDOW` (`21..5`).
3. **Signal 3 — Descriptor Correlation (`findExplicitDescriptorMatch`):**
   - Normalize (`lowercase`, strip punctuation, collapse whitespace); require length $\ge 8$.
   - Exact match → `EXACT_LOCATION_DESCRIPTION`.
   - Else remove 71 `INVESTIGATIVE_STOP_WORDS`; require $\ge 2$ shared tokens (`len >= 2`) **and** at least 1 distinctive token (`len >= 3`) not in 26 `GENERIC_PLACE_WORDS` → `SHARED_LANDMARK_PHRASE`. *(Single-token or name-only matches are explicitly rejected.)*
4. **Canonical Deterministic ID (`generatePatternId`):**
   ```ts
   const rawKey = `${category}:${[caseIdA, caseIdB].sort().join(':')}:${[recordIdA, recordIdB].sort().join(':')}`;
   const hash = crypto.createHash('sha256').update(rawKey).digest('hex').slice(0, 12);
   // Returns PAT-GEO-<hash>, PAT-TMP-<hash>, PAT-DSC-<hash>, or PAT-MSIG-<hash>
   ```
5. **Ordinal Priority Scoring (`computeReviewPriority`):**
   - `HIGH`: `signals.length >= 3`, OR (`signals.length >= 2 && effectiveDistanceKm <= 2.0 && timeDeltaHours <= 36.0`).
   - `MEDIUM`: `signals.length >= 2`, OR `effectiveDistanceKm <= 1.0`.
   - `LOW`: single-signal matches outside `1.0 km`.

### 4.5 Investigation Recommendation Rules (`recommendation.service.ts`)
Deterministic rule engine (no ML or numeric scoring; sorted by presence in 4 rule passes, all annotated `humanReviewRequired: true`):
1. `UNASSIGNED_LEAD_VERIFICATION` (`HIGH`, due `+24h`): `verificationStatus === NEW && !assignedUserId && activeTasks.length === 0`.
2. `CONTRADICTORY_OBSERVATION_CLARIFICATION` (`HIGH`, due `+48h`, max 3): pairs from `evaluateAllCaseObservations(..., 'PEDESTRIAN', 4.5)` classified as `POTENTIAL_VELOCITY_CONTRADICTION`.
3. `STALE_LEAD_TRIAGE` (`MEDIUM`, due `+72h`): `(NEW || UNDER_REVIEW)` and `(now - reportedAt) > 48 h` and `activeTasks.length === 0`.
4. `UNCHECKED_SEARCH_AREA_CANVASS` (`MEDIUM`, due `+24h`): active `SearchZoneHypothesis` exists and no active task title contains `'search'`/`'canvass'` or description contains `'search zone'`.

### 4.6 Analytics Statistics & CSV Injection Defense (`analytics.util.ts`)
- **Resolution & Completion Mean/Median:** Exact arithmetic mean and median (sorted array midpoint or average of middle two) rounded to 1 decimal place.
- **CSV Formula Neutralization (`sanitizeCsvCell`):**
  ```ts
  if (/^\s*[\=\+\-\@\t\r]/.test(str)) {
    str = `'${str}`;
  }
  return `"${str.replace(/"/g, '""')}"`;
  ```

### 4.7 Security Mechanisms (Auth, Hashing, Storage, Rate Limiting)
- **Passwords:** `bcryptjs` with 10 salt rounds in `seed.ts`; constant-time-safe `bcrypt.compare` in `AuthService.login`.
- **JWT & Fail-Closed Revocation:** HS256 JWT (`8h` expiry, UUID `jti`) checked against `TokenRevocationStore` prior to signature verification; atomic `.tmp` + `renameSync` writes; corrupted JSON sets `isCorrupted = true` and fails closed with `503`.
- **Login Rate Limiter (`middleware/rateLimiter.ts`):** In-memory per-IP window (`AUTH_RATE_LIMIT_WINDOW_MS = 300000` ms / 5 min; `AUTH_RATE_LIMIT_MAX = 10` in dev/prod, `100` in staging/test), returning `429` with `Retry-After`.
- **Attachment Integrity & Path Traversal Defense:** Magic-byte prefix checks (JPEG/PNG/PDF/WebP), null-byte check (text/JSON/CSV), SHA-256 digest (`crypto.createHash('sha256')`), UUIDv4 `storageKey`, and `LocalStorageProvider.resolveSafePath` (`SAFE_STORAGE_KEY_REGEX` + `path.relative` boundary check).
- **Log Redaction (`utils/logger.ts`):** `sanitizeContext` redacts keys matching `password`, `passwordhash`, `token`, `jwt`, `secret`, `authorization`, `cookie`, `refreshtoken`, `bearer`, and token strings >200 chars.

---

## 5. Database

### 5.1 All 14 Entities & Relationships (`apps/api/prisma/schema.prisma`)

| Table (`@@map`) | Prisma Model | Key Relationships & Delete Rules |
| --- | --- | --- |
| `jurisdictions` | `Jurisdiction` | 1:N `User` (`Restrict`), 1:N `InvestigationCase` (`Restrict`) |
| `users` | `User` | N:1 `Jurisdiction`; 1:N assignments, leads, tasks, hypotheses, exclusions, reconsiderations, events, auditLogs |
| `person_profiles` | `PersonProfile` | 1:N `InvestigationCase` (`Restrict`) |
| `investigation_cases` | `InvestigationCase` | N:1 `PersonProfile`, N:1 `Jurisdiction`; 1:N (`Cascade`) assignments, leads, evidence, tasks, observations, hypotheses, exclusions, events; 1:N `AuditLog` (`SetNull`) |
| `case_assignments` | `CaseAssignment` | N:1 `InvestigationCase` (`Cascade`), N:1 `User` (`Restrict`) |
| `lead_sightings` | `LeadSighting` | N:1 `InvestigationCase` (`Cascade`), N:1 `User` (`SetNull`); 1:N `EvidenceItem`, `InvestigationTask`, `LocationObservation` (`SetNull`) |
| `evidence_items` | `EvidenceItem` | N:1 `InvestigationCase` (`Cascade`), N:1 `LeadSighting` (`SetNull`); 1:N `Attachment` (`Cascade`) |
| `attachments` | `Attachment` | N:1 `EvidenceItem` (`Cascade`) |
| `investigation_tasks` | `InvestigationTask` | N:1 `InvestigationCase` (`Cascade`), N:1 `LeadSighting` (`SetNull`), N:1 `User` (`SetNull`) |
| `location_observations` | `LocationObservation` | N:1 `InvestigationCase` (`Cascade`), N:1 `LeadSighting` (`SetNull`); 1:N `ObservationExclusion` (`Cascade`) |
| `search_zone_hypotheses` | `SearchZoneHypothesis` | N:1 `InvestigationCase` (`Cascade`), N:1 `User` (`Restrict`); 1:N `ObservationExclusion` (`SetNull`) |
| `observation_exclusions` | `ObservationExclusion` | N:1 `LocationObservation` (`Cascade`), N:1 `InvestigationCase` (`Cascade`), N:1 `SearchZoneHypothesis` (`SetNull`), N:1 `User` excludedBy (`Restrict`), N:1 `User` reconsideredBy (`SetNull`) |
| `case_events` | `CaseEvent` | N:1 `InvestigationCase` (`Cascade`), N:1 `User` (`SetNull`) |
| `audit_logs` | `AuditLog` | N:1 `User` (`SetNull`), N:1 `InvestigationCase` (`SetNull`) |

### 5.2 Important Fields and Their Purposes
- `InvestigationCase`: `caseReference` (`CAS-YYYY-NNNN` unique), `caseState` (administrative status), `tracingOutcome` (physical locating status), `lastActivityAt` (activity sorting/analytics), `closedAt` & `closureReason` (closure audit invariant).
- `LeadSighting`: `leadReference`, `sourceType` (`CITIZEN_TIP`, `WITNESS_STATEMENT`, `OFFICER_PATROL`, `CCTV_REVIEW`, `SYNTHETIC_TELCO`, `SYNTHETIC_FINANCIAL`), `verificationStatus`, `latitude`/`longitude`/`locationUncertaintyMeters`, `findings`.
- `EvidenceItem` & `Attachment`: `accessClassification` (`INTERNAL`/`RESTRICTED`/`CONFIDENTIAL`), `sourceProvenance`, `storageKey` (opaque UUID), `sha256Checksum` (64-char hex), `fileSizeBytes` (`BigInt`).
- `LocationObservation`: `observationType`, `latitude`, `longitude`, `locationUncertaintyMeters` (default `100.0`), `observedAt`, `reliabilityScore`.
- `SearchZoneHypothesis`: `geometryGeojson` (`Json` GeoJSON Polygon Feature), `calculationMethod`, `assumptions` (`String[]`), `isActive` (marks primary vs. alternate/historical).
- `ObservationExclusion`: `isCaseLevel`, `hypothesisId`, `reason`, `isActive`, `reconsideredAt`, `reconsiderationReason`.
- `AuditLog`: `action`, `entityType`, `entityId`, `previousStateJson`, `newStateJson`, `reason`, `ipAddress`, `userAgent`.

### 5.3 Seeded Synthetic Data (`apps/api/prisma/seed.ts`)
- **4 Jurisdictions:** `JUR-DEL-NORTH` (10 cases), `JUR-DEL-SOUTH` (9), `JUR-UP-NOIDA` (8), `JUR-HAR-GUR` (8).
- **5 Users:** 1 per `Role` (all hashed with `Password123!`).
- **35 `PersonProfile` & 35 `InvestigationCase`:** `OPEN`: 20, `UNDER_REVIEW`: 6, `REPORTED`: 6, `CLOSED`: 3.
- **35 `CaseAssignment`** (all active `PRIMARY_OFFICER` = `officer.sharma@tracegrid.local`), **35 `CaseEvent`** (`CASE_CREATED`).
- **124 `LeadSighting` (`LEAD-2026-0001`..`0124`)**, **71 `InvestigationTask`** (8 overdue `CRITICAL`/`PENDING`, 17 `COMPLETED`, 30 `IN_PROGRESS`, 16 `CANCELLED`).
- **46 `EvidenceItem`**, **30 `Attachment`** *(DB metadata only—no binary files on disk for seeded attachments)*, **45 `LocationObservation`** (3 each on `CAS-2026-0001`..`0015`), **1 `SearchZoneHypothesis`** (on `CAS-2026-0001`), **1 `AuditLog`** (on `CAS-2026-0004`).

### 5.4 Data Validation and Integrity
- **Database level:** `UUID` primary keys, unique constraints (`email`, `code`, `syntheticId`, `caseReference`, `leadReference`, `evidenceReference`, `storageKey`, `taskReference`), cascading vs. `Restrict` FKs (`verify-database.ts` verifies `P2002` and `P2003`).
- **API level:** Strict Zod DTOs (`.strict()` on PATCH endpoints), coordinate bounds (`[-90, 90]` / `[-180, 180]`), positive uncertainty caps, state-transition validation, open-task closure guard, and `CWE-1236` CSV escaping.

---

## 6. Live Demonstration Guide

### 6.1 Exact Startup Instructions (After Restarting Windows)
1. Open PowerShell in `C:\Users\prashanth\Downloads\tracegrid` (or double-click `start-tracegrid.bat`).
2. Run:
   ```powershell
   .\start-tracegrid.ps1
   ```
   *(This starts portable PostgreSQL 16 from `%LOCALAPPDATA%\tracegrid-pg` on `127.0.0.1:5432`, launches the Express API on `http://localhost:5000`, and launches the Vite dev server on `http://localhost:5173`.)*
3. Open **http://localhost:5173** in Chrome/Edge.
4. To stop all services cleanly afterward, run `.\stop-tracegrid.ps1`.

### 6.2 Demo Credentials & Best Account per Feature
*(Password for all accounts: `Password123!`)*

| Account | Role | Scope | Best Features to Demonstrate |
| --- | --- | --- | --- |
| `supervisor.roy@tracegrid.local` | `SUPERVISOR` | North District (10 cases) | **Primary Demo Account:** Full workflow including State Transitions, Reopen, Officer/Lead Assignments, `CONFIDENTIAL` Evidence, `Supervisory Audit Trail`, Patterns, Analytics & CSV Export |
| `officer.sharma@tracegrid.local` | `CASE_OFFICER` | North District (10 cases) | Field lead lodgement/verification, Tasks completion, Search Radius calculator, Recommendations acceptance (and showing RBAC denial of `CONFIDENTIAL` evidence & Supervisory Audit Logs) |
| `admin.root@tracegrid.local` | `SYSTEM_ADMIN` | Global (35 cases) | Multi-jurisdiction Case Register filtering, Platform-Wide Operations Dashboard & Cross-District Pattern Queue (`CAS-2026-0002`, `CAS-2026-0003`, `CAS-2026-0004`) |
| `clerk.verma@tracegrid.local` | `DATA_CLERK` | North District | Intake-only Case Registration, Lead Lodgement, and Evidence Registration |
| `reviewer.mehta@tracegrid.local` | `READ_ONLY_REVIEWER` | North District | Demonstrating strict read-only oversight (all mutation buttons hidden/blocked; `RESTRICTED`/`CONFIDENTIAL` evidence hidden) |

### 6.3 Best Synthetic Case for Comprehensive Demonstration
**`CAS-2026-0001` — Aarav Sharma (`JUR-DEL-NORTH`, `OPEN`, `HIGH` priority)**
Why it is the single richest case:
- Accessible immediately by `supervisor.roy@tracegrid.local` and `officer.sharma@tracegrid.local`.
- Contains **3 leads** including `LEAD-2026-0001` (`DISPROVED` via CCTV while the parent case properly stays `OPEN`) and duplicate Metro Gate 2 sightings (`LEAD-2026-0002`, `0003`).
- Contains **2 overdue `CRITICAL` tasks** (`TSK-2026-0001`, `TSK-2026-0002`) — proves the closure blocker invariant if you attempt to close `CAS-2026-0001`.
- Contains **3 `LocationObservation`s** (`WITNESS_SIGHTING`, `SYNTHETIC_TELCO_CELL`, `SYNTHETIC_POS_TRANSACTION`) + the **only seeded `SearchZoneHypothesis`** (`Pedestrian Dispersal Zone — North Campus Environs`).
- Produces **HIGH-priority 3-signal cross-case pattern matches** against `CAS-2026-0005` and `CAS-2026-0007`.

*(Note: Seeded observations in `CAS-2026-0001` are spaced ~0.3 km apart at 1 h intervals, so they do not conflict initially. Lodging one conflicting lead during the demo triggers a live velocity contradiction on the map.)*

### 6.4 Step-by-Step Live Demonstration Sequence
1. **Login & RBAC (`http://localhost:5173`):** Click the **Supervisor (`supervisor.roy@tracegrid.local`)** quick-login button → lands on **Case Register** showing 10 North District cases (out of 35 total).
2. **Open `CAS-2026-0001` & Inspect Overview + Map:** Click `CAS-2026-0001` → verify Subject Profile, Open/Not-Traced status, Leaflet map with numbered markers, uncertainty circles, dashed clue chain, and amber search-zone polygon.
3. **Trigger & Inspect Live Velocity Contradiction + Search Radius:**
   - Go to **Leads & Sightings** tab → click **Lodge Lead** → submit synthetic input:
     - Source Type: `SYNTHETIC_TELCO`
     - Narrative: `Cell tower Sector-62 Noida ping shortly after library sighting.`
     - Latitude: `28.6279`, Longitude: `77.3649`, Uncertainty (m): `200`
     - Observed At: **10 minutes after** the latest observation timestamp shown in Overview (e.g., `2026-10-12T10:10` if latest is `10:00`, or adjust to match the displayed observation time + 10 min).
   - Return to **Overview & Map** → a **dashed red contradiction vector** appears! Click it to inspect `ContradictionDetailModal` (`effectiveMinDistanceKm`, `requiredSpeedKmh`, and disclaimer).
   - Click **Search Radius Calculator** → choose `PEDESTRIAN` (`4.5 km/h`) → click **Calculate & Persist** → polygon updates dynamically with rationale.
   - Click a conflicting marker → **Inspect / Exclusion Lifecycle** → exclude the observation with a ≥5-char reason (e.g., `Unverified telco ping conflicting with CCTV`) → watch the red vector disappear without deleting the observation.
4. **Show Closure Invariant & Task Coordination:**
   - Click **Transition State** → try transitioning `CAS-2026-0001` to `CLOSED` → observe the **`409` blocker error** because `TSK-2026-0001`/`0002` are still open!
   - Open **Recommendations** drawer → review a suggestion → click **Review & Accept** to convert it into a `PENDING` task in **Investigation Tasks**.
5. **Leads & Evidence Upload/Download:**
   - Open **Leads & Sightings** → highlight `LEAD-2026-0001` (`DISPROVED`, proving parent case remains `OPEN`).
   - Open **Evidence & Custody** → click **Register Evidence** → register an item → open it and upload a small real `.png`, `.pdf`, or `.txt` file (`≤10 MB`) → verify SHA-256 checksum appears and click **Download** to stream it back. *(Avoid clicking Download on seeded `evidence_doc_1.pdf`, which only has DB metadata and no file on disk.)*
6. **Dual-Tier Timeline vs. Supervisory Audit Trail:**
   - Open **Activity Timeline** (chronological events) and **Supervisory Audit** (expand JSON `previousStateJson`/`newStateJson` diffs).
7. **Pattern Queue, Operations Dashboard & CSV Export:**
   - Open **Pattern Queue** in Navbar → inspect a `HIGH` priority `MULTI_SIGNAL_ASSOCIATION` candidate on `CAS-2026-0001` → submit a review (`RELEVANT_FOR_FOLLOWUP` + rationale).
   - Open **Operations Dashboard** → show KPI cards, state bar, assignee workload, and 30D trends. Switch persona in Navbar to **`Admin Root`** (`admin.root@tracegrid.local`) → switch scope to **Platform-Wide** (35 cases across 4 jurisdictions).
   - Open **Reports & CSV** → click **Download CSV** → open CSV to verify structured metrics.
8. **RBAC Contrast:** Switch persona in Navbar to **`Read-Only Reviewer`** (`reviewer.mehta@tracegrid.local`) → confirm all mutation buttons and `Supervisory Audit` tab disappear.

### 6.5 Features Requiring Internet Connectivity
- **Map Background Tiles Only:** Leaflet fetches raster map tiles from `https://tile.openstreetmap.org/{z}/{x}/{y}.png` in the browser. If offline, vector markers, uncertainty circles, contradiction lines, and GeoJSON search-zone polygons still render over a blank dark canvas, and **every backend/API/database feature continues working 100% locally**.

### 6.6 Troubleshooting & Backup Demo Options
- **Port already in use / failed start:** Run `.\stop-tracegrid.ps1`, then `.\start-tracegrid.ps1`.
- **PostgreSQL fails to start (`postmaster.pid` stale lock):** `start-tracegrid.ps1` auto-removes stale `postmaster.pid` when `postgres.exe` is not running; logs are in `%LOCALAPPDATA%\tracegrid-pg\postgres.log`.
- **Reset demo data to clean state:** Run `npm run db:seed` (note: seeded rows are upserted; to wipe newly created demo leads/exclusions first, run `npx --workspace=@tracegrid/api prisma migrate reset --force`).
- **Backup automated demo (if UI clicks fail during viva):** Run `npm run test:db` (21 checks) and `npm run test:checkpoint7a` / `test:checkpoint5a` in PowerShell to demonstrate verified automated integration execution.

---

## 7. Academic Evaluation

### 7.1 Research Contribution
1. **Formalizing Uncertainty-Aware Spatio-Temporal Triage:** Demonstrates how incorporating sensor/witness error bounds ($d_{\min} = \max(0, d_{\text{raw}} - (u_A + u_B))$) and travel-mode ceilings prevents false positives in missing-person clue screening.
2. **Non-Destructive Multi-Hypothesis Geospatial Modeling:** Avoids centroid-averaging distortion by keeping competing anchors as separate GeoJSON hypotheses and logging reversible exclusions (`ObservationExclusion`).
3. **Explainable Cross-Case Correlation without Black-Box ML:** Combines spatial, temporal, and stopword/generic-place-filtered keyword matching with deterministic SHA-256 pattern IDs and mandatory human review.

### 7.2 Technical Novelty
- Strict separation of **Administrative Case State** vs. **Physical Tracing Outcome** paired with **Task-Gated Closure Invariants**.
- Dual-tier observability separating investigator **Case Events** from supervisor-restricted **State-Diff Audit Logs**.
- **Fail-Closed Token Revocation** (`TokenRevocationStore` returning `503` on store corruption) combined with **CWE-1236 CSV Formula Sanitization** and magic-byte attachment verification.

### 7.3 Implementation Methodology
Iterative **Checkpoint-Driven Engineering (Checkpoints 0 through 7C)** documented in `docs/CHECKPOINTS.md`:
- *Checkpoints 0–2:* Monorepo architecture, formal API/data contracts, PostgreSQL + Prisma schema, deterministic synthetic seeder.
- *Checkpoints 3–4:* Auth/RBAC/jurisdiction isolation, case workspace, leads/tasks/evidence workflows, private local storage.
- *Checkpoints 5–6:* Geospatial contradiction & search-zone engine, observation exclusions, task recommendations, cross-case pattern analysis, operations analytics & CSV reporting.
- *Checkpoint 7:* Security audit, reliability/backup hardening, unprivileged multi-stage Docker + Nginx staging stack.

### 7.4 Actual Testing Performed and Available Results
- **Tests Directly Executed in This Session:**
  - `npm run build` (`@tracegrid/api` `tsc` + `@tracegrid/web` `tsc && vite build`): **Passed** (`0` errors, after restoring `storage.provider.ts`).
  - `npm run test:db` (`scripts/verify-database.ts`): **21 / 21 assertions passed** against live PostgreSQL 16.
  - `npm run test:health` + live `http://localhost:5173/`: **Passed** (`HTTP 200`, `database: "connected"`, `tokenRevocation: "healthy"`).
  - Live Vite-proxy API verification across all 5 demo logins, cases, leads, tasks, evidence, events, audit logs, geospatial endpoints, pattern analysis, analytics, CSV export, and logout token revocation (`401`): **All passed**.
- **Repository Test Suites Available (`scripts/`):**
  - 16 TypeScript/JS verification scripts (`verify-database.ts`, `verify-health.js`, `verify-backup-restore.ts`, `verify-staging-e2e.ts`, `test-api.ts`, `test-auth-gate-and-jurisdiction.ts`, `test-checkpoint3b.ts` through `test-checkpoint7c.ts`).
  - *Note:* `docs/CHECKPOINTS.md` records historical pass summaries for those suites, while saved test-run log artifacts are not committed in git; only `npm run build`, `test:db`, `test:health`, and the live API checks above were re-executed in this session.

### 7.5 Advantages
- End-to-end type safety (Prisma + Zod + TypeScript across backend and frontend).
- Zero external API keys or paid cloud dependencies required (runs locally with PostgreSQL + OpenStreetMap tiles).
- Strong defense-in-depth: bcrypt, JWT revocation, rate limiting, Helmet, CORS allowlist, magic-byte checks, path-traversal guards, pre-query jurisdiction scoping, and CSV injection escaping.

### 7.6 Limitations (Verified in Source Code)
1. **Simplified Radial Spatial Model:** Search zones are circular Euclidean/spherical buffers (`speed * time + uncertainty`, capped at `150 km`) without road-network routing, terrain elevation, or transport schedules.
2. **Single-Instance State:** `TokenRevocationStore` (local JSON file) and `LoginRateLimiter` (in-memory `Map`) do not share state across multiple backend replicas (Redis/KeyDB required for horizontal scaling).
3. **Peer Scan Cap & N+1 Pattern Backlog:** `PatternService` evaluates at most `60` peer cases per case, and `AnalyticsService.getPatternReviewBacklog` loops `analyzeCasePatterns` per case.
4. **UI/API Wiring Gaps:** Observation `Reconsider` flow is unreachable in `CaseMapCanvas.tsx` (`activeExclusion` passed as `null`/`undefined`); `generateAlternateHypotheses` (`/search-zones`) is unused by the calculator UI (which calls `/search-radius` without passing alternate toggles); lead/task/evidence edit UI modals are absent; `OperationsHub` tab state doesn't sync when switching `/operations` ↔ `/patterns` ↔ `/reports` via navbar without remount.
5. **Minor Code & Seeder Quirks:** `GET /api/health` hardcodes `database: 'connected'`; `audit.controller.ts` lacks UUID param validation (returning `500` on invalid UUIDs); `.mp4`/`.wav`/`.mp3` lack magic-byte checks; seeded attachments lack binary files on disk; `concurrently` for `npm run dev:all` is not in `package.json` dependencies.

### 7.7 Future Scope
- Integrate road-network isochrones (e.g., OSRM / OpenRouteService) for realistic transit-aware search polygons.
- Migrate `TokenRevocationStore` and `LoginRateLimiter` to Redis for multi-instance deployment.
- Persist cross-case patterns and review states in a dedicated `CrossCasePattern` table instead of scanning `AuditLog` dynamically.
- Wire `ObservationExclusion` listing into `CaseMapCanvas.tsx` to unlock UI observation reconsideration and sync calculator exclusions.
- Add S3-compatible object storage adapter implementing `StorageProvider`, user management endpoints, and real DB `SELECT 1` probing in `/api/health`.

### 7.8 Potential Jury and Viva Questions with Answers
1. **Q: Why does TraceGrid use deterministic velocity bounds instead of a machine learning model to predict a missing person's location?**
   *A:* In real investigations, training data is sparse, noisy, and high-stakes; black-box predictions risk misleading field teams. TraceGrid uses transparent, explainable physical bounds (Haversine distance minus sensor uncertainty divided by elapsed time) and explicitly labels outputs as decision-support hypotheses requiring human review.
2. **Q: How do you prevent false velocity contradictions caused by inaccurate cell-tower coordinates?**
   *A:* `evaluateObservationPair` subtracts the combined `locationUncertaintyMeters` of both observations from the raw Haversine distance ($d_{\min} = \max(0, d_{\text{raw}} - (u_A + u_B))$) before computing required speed, and applies a +20% tolerance margin over the travel mode's speed ceiling.
3. **Q: What happens when two sightings conflict—does the system average them?**
   *A:* No. Averaging two distant sightings creates a meaningless midpoint over unvisited terrain. TraceGrid flags the conflict (`POTENTIAL_VELOCITY_CONTRADICTION`), lets analysts exclude a clue non-destructively (`ObservationExclusion`), or generates up to 3 separate competing anchor hypotheses (`generateSearchZones`).
4. **Q: How do you guarantee a disproved lead or unfinished task doesn't corrupt case status?**
   *A:* `CaseState` (`OPEN`/`CLOSED`) and `TracingOutcome` (`NOT_TRACED`, `TRACED_VERIFIED`, etc.) are independent fields. `LeadService` never changes `caseState` when marking a lead `DISPROVED`, and `CaseService.transitionState` queries active tasks (`PENDING`/`IN_PROGRESS`) and throws `409 Conflict` if any remain open during closure.
5. **Q: How is cross-jurisdiction unauthorized access (IDOR) prevented?**
   *A:* Non-`SYSTEM_ADMIN` users carry a `jurisdictionId` inside their signed JWT. Both list queries (pre-query `WHERE` filtering) and single-record endpoints (`enforceJurisdictionScope`) verify `actorUser.jurisdictionId === case.jurisdictionId`, returning `403 Forbidden` otherwise.
6. **Q: If JWTs are stateless, how does logout actually invalidate a token?**
   *A:* `POST /api/v1/auth/logout` registers the JWT in `TokenRevocationStore` (in-memory `Map` atomically persisted to `revoked_tokens.json`) until its `exp` timestamp. `authenticate` checks `isRevoked(token)` before `jwt.verify()`, and fails closed (`503`) if the revocation file is corrupted.
7. **Q: How do you secure evidence file uploads and CSV exports?**
   *A:* Uploads are buffered in memory (≤10 MB), checked against an extension whitelist, validated via file magic bytes (JPEG, PNG, PDF, WebP) and null-byte checks (text/CSV/JSON), SHA-256 hashed, saved under random UUID keys outside the web root, and streamed only after jurisdiction + classification clearance checks. CSV cells beginning with `=`, `+`, `-`, `@`, `\t`, or `\r` are prefixed with `'` to prevent `CWE-1236` formula injection.
8. **Q: What distinguishes `CaseEvent` from `AuditLog`?**
   *A:* `CaseEvent` is an operational activity timeline visible to all authorized case personnel (`CASE_CREATED`, `LEAD_REGISTERED`, `TASK_COMPLETED`), while `AuditLog` captures security/compliance state diffs (`previousStateJson`, `newStateJson`, `reason`, `ATTACHMENT_DOWNLOADED`, `USER_LOGOUT`) restricted to `SUPERVISOR` and `SYSTEM_ADMIN`.

---

## 8. Implementation Verification

| Category | Exact Verified Status in Repository |
| --- | --- |
| **Fully Implemented & Functional** | • JWT auth (`login`, `logout`, `me`), 10-round `bcryptjs` hashing, fail-closed `TokenRevocationStore`, IP login rate limiter<br>• 5-role RBAC & jurisdiction pre-query + single-record isolation<br>• Case Register, Case Creation, Metadata Update, State Machine (`REPORTED`→`UNDER_REVIEW`→`OPEN`→`CLOSED`), Reopen, Assignments, Outcome Management, Task-gated Closure Invariant<br>• Leads CRUD, Assignment, Verification Outcomes, auto-creation of `LocationObservation`, disproved-lead invariant<br>• Tasks CRUD, Assignment, Completion, Cancellation, dynamic `isOverdue`<br>• Evidence CRUD, 3-tier classification gating, multipart upload (≤10 MB), magic-byte validation (JPEG/PNG/PDF/WebP), SHA-256 checksums, `LocalStorageProvider`, audited streaming downloads<br>• Geospatial Haversine matrix, uncertainty subtraction, contradiction flagging, `SearchZoneHypothesis` GeoJSON polygon generation, `ObservationExclusion` & `reconsiderObservation` backend APIs<br>• Investigation Recommendations & acceptance into `InvestigationTask`<br>• Cross-case pattern analysis (spatial/temporal/descriptor + SHA-256 IDs) & review recording<br>• Operations Analytics (`caseload`, `trends`, `tasks`, `patterns`, JSON/CSV report with `CWE-1236` escaping)<br>• Dual-tier `CaseEvent` timeline & `SUPERVISOR`/`SYSTEM_ADMIN` `AuditLog` viewer<br>• Multi-stage Dockerfiles, Nginx reverse proxy, `docker-compose.staging.yml`, PostgreSQL backup/restore scripts |
| **Partially Implemented** | • **Observation Reconsideration UI:** Backend `POST .../reconsiderations` works, but `CaseMapCanvas.tsx` passes `null`/`undefined` for `activeExclusion` so the UI never displays active exclusions or the Reconsider button.<br>• **Competing Anchor Hypotheses in UI:** `/search-zones` creates up to 3 competing hypotheses, whereas UI calls `/search-radius` without exposing `generateAlternateHypotheses` toggles.<br>• **Frontend Edit Forms:** Backend `PATCH` endpoints exist for Leads, Tasks, and Evidence, but have no UI modals.<br>• **Audio/Video Magic Bytes:** `.mp4`, `.wav`, `.mp3` skip magic-byte verification and trust client `file.mimetype`.<br>• **Health DB Probe:** `/api/health` hardcodes `database: 'connected'` instead of running a live SQL ping.<br>• **Audit UUID Validation:** `audit.controller.ts` omits `uuidParamSchema` (returns `500` on malformed UUIDs).<br>• **OperationsHub Tab Sync:** `activeTab` does not update via `useEffect` when switching `/operations` ↔ `/patterns` ↔ `/reports` via navbar without remount.<br>• **Auth 401 Handler Gaps:** `uploadAttachment`, `downloadAttachment`, and `downloadOperationalReportCsv` bypass `apiRequest()`'s global `401` logout hook. |
| **Simulated / Heuristic** | • **Geospatial Travel Assumptions:** Circular buffer (`speed * time + uncertainty`, capped at `150 km`) without road-network routing; hardcoded `'PEDESTRIAN'` (`4.5 km/h`) in `RecommendationService`.<br>• **Synthetic Telco & Financial Feeds:** `SYNTHETIC_TELCO`, `SYNTHETIC_FINANCIAL`, `SYNTHETIC_TELCO_CELL`, and `SYNTHETIC_POS_TRANSACTION` are synthetic/seeded records (`[SIMULATED]` descriptions)—there is no live telecom or banking integration.<br>• **In-Memory Rate Limiter & Local File Token Store:** Single-node implementations (documented in `docs/OPERATIONS.md` as requiring Redis for multi-node scaling). |
| **Hardcoded / Seeded Data** | • `DEMO_ACCOUNTS` and `'Password123!'` quick-login personas in `AuthContext.tsx` & `LoginPage.tsx`.<br>• 4 Jurisdictions, 5 Users, 35 Cases (`CAS-2026-0001`..`0035`), 124 Leads, 71 Tasks, 46 Evidence items, 30 PDF attachment metadata rows *(no binary files on disk for seeded attachments)*, 45 Observations, 1 Hypothesis, and 1 AuditLog in `seed.ts`.<br>• Default map center `[28.6139, 77.2090]` (Delhi) in `CaseMapCanvas.tsx`; static `"OPS-v0.1"` navbar badge.<br>• Workspace-created `apps/api/src/modules/evidence/storage/storage.provider.ts` (added locally because `.gitignore`'s `storage/` rule excluded it from git). |
| **Proposed / Unimplemented** | • **User Registration / Profile / Password Management UI & API:** No endpoints exist to create users or change passwords.<br>• **Multi-Node Shared Store (Redis/KeyDB):** Explicitly documented as future scaling work in `docs/OPERATIONS.md`.<br>• **Cloud Object Storage Provider (S3/GCS):** Abstract `StorageProvider` interface exists, but only `LocalStorageProvider` is implemented.<br>• **Live Telecom/Bank/CCTV External Integrations & Road-Network Isochrone Routing:** Not present in codebase.<br>• **Dedicated `CrossCasePattern` Persistence Table:** Pattern reviews are currently reconstructed by querying `AuditLog`. |
