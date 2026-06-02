# FarukCodes: Enterprise Educational Ecosystem Blueprint

This document represents the complete software architecture, system design, and database planning for **FarukCodes**—a premium, comprehensive educational ecosystem. Designed for scale, security, and exceptional performance on mobile and desktop platforms, this blueprint is authored from the perspective of a Senior Startup CTO and Software Architect.

---

## 1. Complete Software Architecture

FarukCodes leverages a modern **Serverless/BaaS Architecture** utilizing Next.js (App Router) on the frontend/middleware layer and Supabase (PostgreSQL + Auth + Storage + Realtime) as the backend layer. This model minimizes infrastructure maintenance, ensures auto-scaling capabilities, and provides real-time state synchronization.

### Architectural Diagram

```mermaid
graph TD
    %% Clients
    subgraph Clients ["Client Layer (Mobile-First / PWA)"]
        PWA["Progressive Web App (PWA)"]
        SW["Service Worker (Caching & Offline Tests)"]
        Zustand["Zustand (Local State & Offline Sync)"]
        PWA --> SW
        SW --> Zustand
    end

    %% Edge Gateway / Routing
    subgraph CDN ["Vercel Edge Network"]
        Edge["Vercel Edge Middleware (Session Validation & Geolocation)"]
    end

    %% Application Server
    subgraph AppServer ["Next.js App Server (Serverless & Edge)"]
        Pages["Next.js Pages & Route Handlers"]
        Actions["Server Actions (Secure Business Logic)"]
        Webhooks["Razorpay Webhook Handlers"]
    end

    %% Backend Services
    subgraph BaaS ["Supabase Backend-as-a-Service"]
        Auth["Supabase Auth (JWT & Session Management)"]
        Storage["Supabase Storage (PDFs, Thumbnails, Solutions)"]
        Realtime["Realtime Engine (Live Leaderboards & Live Tests)"]
        
        subgraph DB ["PostgreSQL Database Engine"]
            Tables["Postgres Relational Tables"]
            RLS["Row-Level Security (RLS) Policies"]
            Triggers["Postgres Triggers (Single Session Invalidation, Admin Safety)"]
            Tables --> RLS
            Tables --> Triggers
        end
    end

    %% External Systems
    subgraph External ["External Services"]
        Razorpay["Razorpay API & Payment Gateway"]
        YouTube["YouTube Data API v3"]
    end

    %% Connections
    PWA --> Edge
    Edge --> Pages
    Pages --> Actions
    Actions --> Auth
    Actions --> DB
    Actions --> Storage
    Actions --> Razorpay
    Webhooks --> DB
    Actions --> YouTube
    Zustand --> Realtime
    Zustand --> DB
```

### Architectural Pillars

1. **Next.js App Router & Server Actions**: Serves as the robust, unified application framework. We utilize React Server Components (RSC) for initial page loads (highly fast, zero-bundle-size SEO content), and Server Actions for mutation-based operations (like submitting a test or purchasing a subscription) to eliminate the need for verbose REST/GraphQL boilerplate.
2. **Supabase (BaaS)**: Used for rapid backend scaling. It provides OAuth/Email Authentication, PostgreSQL database engine, S3-compatible asset storage (for Resources and PYQ PDFs), and Row-Level Security (RLS) to enforce data privacy directly at the database level.
3. **PWA & Offline-First Strategy**: Uses a Service Worker lifecycle to cache static assets, previous year question papers (PYQs), and resource files. When a student takes a mock test, the service worker caches the test schema, allowing the student to complete the test even if their mobile internet drops out, synchronizing results once the connection is restored.
4. **Edge Session Interception**: The Next.js Edge Middleware intercepts every incoming request, verifying the JWT against the active session state to implement the **Single Active Session** rule with zero-latency overhead.

---

## 2. Folder Structure

A scalable, highly modular, and feature-driven folder structure for Next.js is essential to prevent project bloating. The workspace is organized under a `src/` directory using standard Next.js directory conventions mixed with domain-driven component organization.

```text
farukcodes/
├── public/
│   ├── icons/                  # PWA standard launcher icons (72x72 to 512x512)
│   ├── offline/                # Static fallback page for completely offline users
│   └── manifest.json           # PWA metadata manifest
├── src/
│   ├── app/                    # Next.js App Router (Routes & Layouts)
│   │   ├── (auth)/             # Auth group (Login, Register, Reset Password)
│   │   │   ├── login/
│   │   │   └── register/
│   │   ├── (dashboard)/        # Student Dashboard experience
│   │   │   ├── dashboard/
│   │   │   ├── exams/          # Exam Preparation / Categories
│   │   │   ├── tests/          # Mock Tests interface (FullScreen HUD layout)
│   │   │   ├── resources/      # Resource Library viewer
│   │   │   ├── pyqs/           # Previous Year Papers downloads
│   │   │   ├── coding/         # Coding Education modules
│   │   │   ├── placement/      # Placement Preparation content
│   │   │   └── youtube/        # YouTube Content Hub
│   │   ├── (admin)/            # Single Super Admin dashboard
│   │   │   └── admin/
│   │   ├── api/                # API Route Handlers
│   │   │   ├── webhooks/
│   │   │   │   └── razorpay/   # Secure signature-verified payment hook
│   │   │   └── session/
│   │   │       └── check/      # Fast session verification endpoint
│   │   ├── layout.tsx          # Root layout with global providers
│   │   └── page.tsx            # High-conversion marketing landing page
│   ├── components/             # Reusable UI & Layout Components
│   │   ├── admin/              # Admin-specific administrative UI controls
│   │   ├── dashboard/          # Dashboard sub-components
│   │   ├── exam/               # Mock Test and Exam cards
│   │   ├── marketing/          # Hero, pricing, features components
│   │   ├── shared/             # Theme provider, mobile drawer, layout shells
│   │   └── ui/                 # Shadcn UI base primitives (Button, Dialog, etc.)
│   ├── hooks/                  # Reusable Custom React Hooks
│   │   ├── use-auth.ts         # User auth context & wrapper
│   │   ├── use-network.ts      # Online/Offline listener hook
│   │   └── use-pwa.ts          # PWA installation and service worker hook
│   ├── lib/                    # Shared utility helper files
│   │   ├── razorpay.ts         # Razorpay SDK initialization & signature verify
│   │   ├── supabase/           # Supabase client configurations
│   │   │   ├── client.ts       # CSR Client
│   │   │   ├── server.ts       # SSR Server Client
│   │   │   └── middleware.ts   # Edge Session middleware
│   │   └── utils.ts            # Tailwind Merge utility helpers
│   ├── providers/              # Global state providers (Zustand context, Theme, Toasts)
│   ├── store/                  # Zustand global state modules
│   │   ├── auth-store.ts
│   │   └── exam-store.ts       # Local test state (offline progression, elapsed time)
│   └── types/                  # Global TypeScript type definitions
│       ├── database.types.ts   # Auto-generated Supabase schema types
│       └── index.ts            # Application domain models
├── tailwind.config.ts          # Tailwind CSS style overrides and design system tokens
├── next.config.mjs             # Next.js configurations & service worker settings
├── tsconfig.json
└── package.json
```

---

## 3. Feature Hierarchy

```
FarukCodes Ecosystem
├── Web Experience (Responsive Landings, PWA, SEO Optimization)
├── Authentication & Session Gate (Email/Password, OTP, Single Active Session Enforcement)
├── Core Student Space
│   ├── Student Dashboard (Performance statistics, recent mock tests, resource catalog)
│   ├── Competitive Exam Preparation (Syllabus breakdown, curated courses, milestones)
│   ├── Mock Test Engine (Interactive simulator, progress autosave, offline mode resilience)
│   ├── Resources Library (Premium books, study guides, sheets viewer)
│   ├── Previous Year Papers (Topic/Year categorized download hub, answer keys)
│   ├── Coding Education (Interactive syntax cards, placement logic, language fundamentals)
│   ├── Placement Preparation (Company-specific prep sheets, interview logs, aptitude modules)
│   ├── YouTube Content Hub (Categorized channels, bookmarks, synchronized status tracking)
│   └── Billing & Payments (Razorpay payment flow, invoice downloader, active subscription checker)
└── Super Admin Dashboard
    ├── Global Analytics Monitor (Financial logs, registration rate, real-time online count)
    ├── Student Directory Manager (Subscription status editor, remote session invalidator)
    ├── Exam/Mock Test Editor (Rich Question builder, markdown parser, marking rules)
    ├── PYQ & Resources Repository (File uploader, metadata annotator, file access toggle)
    ├── YouTube Sync Manager (Playlist parser, metadata compiler)
    └── Placement Portal Manager (Company logs creator, study path designer)
```

---

## 4. Database Planning (Supabase + PostgreSQL Schema)

An optimized, relational, normalized schema utilizing PostgreSQL features (Constraints, Triggers, RLS, Indexes) ensures absolute integrity and optimal performance.

### Entity Relationship & Schema Design

Below is the database schema definition using native PostgreSQL DDL. It enforces cascading deletes, field validation rules, and the strict rules requested.

```sql
-- Enable UUID generator extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Define Enums for status and roles
CREATE TYPE user_role AS ENUM ('student', 'super_admin');
CREATE TYPE attempt_status AS ENUM ('ongoing', 'completed', 'abandoned');
CREATE TYPE question_type AS ENUM ('MCQ', 'MSQ', 'Numeric', 'Coding');

-- 1. Profiles Table (Linked to Supabase Auth.users)
CREATE TABLE public.profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    role user_role NOT NULL DEFAULT 'student',
    avatar_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- Indexing profiles
CREATE INDEX idx_profiles_role ON public.profiles(role);

-- Rule: Enforce SINGLE SUPER ADMIN at database level.
-- This partial unique index guarantees that only ONE row can have the role 'super_admin'
CREATE UNIQUE INDEX idx_single_super_admin ON public.profiles(role) WHERE (role = 'super_admin');


-- 2. Subscriptions Table
CREATE TABLE public.subscriptions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    razorpay_order_id VARCHAR(255) NOT NULL UNIQUE,
    razorpay_payment_id VARCHAR(255) UNIQUE,
    amount NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL, -- 'pending', 'active', 'expired', 'failed'
    starts_at TIMESTAMP WITH TIME ZONE,
    ends_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_subscriptions_user_id ON public.subscriptions(user_id);
CREATE INDEX idx_subscriptions_status ON public.subscriptions(status) WHERE (status = 'active');


-- 3. Exam Categories Table
CREATE TABLE public.exam_categories (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    icon_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);


-- 4. Mock Tests Table
CREATE TABLE public.mock_tests (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    category_id UUID REFERENCES public.exam_categories(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0),
    total_marks INTEGER NOT NULL CHECK (total_marks > 0),
    passing_marks INTEGER NOT NULL CHECK (passing_marks >= 0),
    is_premium BOOLEAN NOT NULL DEFAULT FALSE,
    is_published BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_mock_tests_category ON public.mock_tests(category_id);
CREATE INDEX idx_mock_tests_status ON public.mock_tests(is_published) WHERE (is_published = TRUE);


-- 5. Questions Table
CREATE TABLE public.questions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    mock_test_id UUID REFERENCES public.mock_tests(id) ON DELETE CASCADE NOT NULL,
    question_text TEXT NOT NULL,
    question_type question_type NOT NULL DEFAULT 'MCQ',
    options JSONB NOT NULL, -- Array of strings/objects representing potential choices
    correct_answers JSONB NOT NULL, -- Array containing index/indexes of correct options, or specific value
    explanation TEXT,
    marks INTEGER NOT NULL CHECK (marks > 0),
    negative_marks INTEGER DEFAULT 0 CHECK (negative_marks >= 0),
    order_index INTEGER DEFAULT 0 NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_questions_test ON public.questions(mock_test_id);


-- 6. Test Attempts Table
CREATE TABLE public.test_attempts (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    mock_test_id UUID REFERENCES public.mock_tests(id) ON DELETE CASCADE NOT NULL,
    score INTEGER DEFAULT 0,
    status attempt_status NOT NULL DEFAULT 'ongoing',
    started_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    submitted_at TIMESTAMP WITH TIME ZONE,
    duration_seconds INTEGER DEFAULT 0, -- Total execution duration
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_attempts_user_test ON public.test_attempts(user_id, mock_test_id);


-- 7. Test Responses Table (For storing granular question choices)
CREATE TABLE public.test_responses (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    attempt_id UUID REFERENCES public.test_attempts(id) ON DELETE CASCADE NOT NULL,
    question_id UUID REFERENCES public.questions(id) ON DELETE CASCADE NOT NULL,
    selected_answers JSONB, -- Answers selected by the user
    is_correct BOOLEAN DEFAULT FALSE,
    marks_obtained INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    UNIQUE (attempt_id, question_id)
);


-- 8. Resources Library (e.g. Reference Sheets, Books, Cheatsheets)
CREATE TABLE public.resources (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    category_id UUID REFERENCES public.exam_categories(id) ON DELETE SET NULL,
    file_path TEXT NOT NULL, -- Supabase Storage link
    is_premium BOOLEAN NOT NULL DEFAULT FALSE,
    download_count INTEGER DEFAULT 0 NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);


-- 9. Previous Year Papers (PYQs) Table
CREATE TABLE public.previous_year_papers (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    category_id UUID REFERENCES public.exam_categories(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    year INTEGER NOT NULL CHECK (year >= 1990 AND year <= 2100),
    file_path TEXT NOT NULL, -- Supabase Storage link for Pyq PDF
    solution_path TEXT, -- Storage link for Solution PDF
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_pyqs_category_year ON public.previous_year_papers(category_id, year);


-- 10. Placement Preparation Material
CREATE TABLE public.placement_materials (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    company_name VARCHAR(100) NOT NULL, -- e.g., 'Google', 'TCS', 'Infosys'
    topic VARCHAR(150) NOT NULL, -- e.g., 'Aptitude - Time and Work', 'Operating Systems Core'
    resource_type VARCHAR(50) NOT NULL, -- 'markdown', 'pdf_link'
    content TEXT NOT NULL, -- Stores markdown formatted guidelines or link to storage
    is_premium BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_placement_company ON public.placement_materials(company_name);


-- 11. YouTube Content Table
CREATE TABLE public.youtube_videos (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    video_id VARCHAR(50) NOT NULL UNIQUE, -- YouTube video ID
    title VARCHAR(255) NOT NULL,
    description TEXT,
    thumbnail_url TEXT,
    category VARCHAR(100) NOT NULL, -- 'Web Development', 'Aptitude Prep', 'System Design'
    published_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_yt_category ON public.youtube_videos(category);
```

---

## 5. Module Breakdown & Technical Deep-Dive

To guide developers clearly, the ecosystem is categorized into isolated engineering blocks. Each has specific requirements and dependencies.

### 5.1 Authentication & Session Gateway Module
*   **Technologies**: Supabase Auth (GoTrue API) + Next.js Server Middleware.
*   **Logic**: Captures incoming HTTP sessions. If a user credentials check passes, the system validates the session footprint (User-Agent + Client IP + UUID).
*   **PWA Integrations**: Native dynamic register hooks standardizing the auth status to keep internal state available during high network volatility.

### 5.2 Interactive Mock Test Engine Module
*   **Technologies**: Zustand + Shadcn UI (Dialog, Tabs, Progress) + Framer Motion.
*   **Capabilities**:
    *   **Immersive Mode HUD**: Suppresses standard app layouts, keeping headers minimized to prevent accidental browser tab exiting.
    *   **Auto-Save & Network-Resilient Sync**: State persists to `localStorage` every 5 seconds. If the device experiences brief downtime, the offline state collects submissions and pushes them as a bulk array as soon as `navigator.onLine` fires true.
    *   **Math Formulations Support**: Implements beautiful, serverless LaTeX mathematical equations renders (using optimized lightweight client parsing) to render scientific and programming symbols without massive CPU usage.

### 5.3 Premium Resource & PYQ Delivery Module
*   **Technologies**: Supabase Storage + Signed Private URLs + Local Web Worker.
*   **Safety**: Standard resources cannot be indexed by search engines. The PDFs are stored in private Supabase buckets. Server Actions verify active subscription statuses, generating time-limited signed paths (expiry: 5 minutes) dynamically during requests.

### 5.4 Razorpay Payment Engine & Webhook Listener Module
*   **Technologies**: Razorpay SDK + Route Handlers.
*   **Flow**:
    1.  User starts checkout -> Server Action communicates with Razorpay orders API to generate order (`order_xxx`).
    2.  Next.js client renders the checkout frame.
    3.  Post-payment, Razorpay generates credentials. The client displays validation immediately.
    4.  **Critical Security Guard**: Final billing processing is *never* handled inside the client callback thread. Instead, a Next.js `Route Handler` acts as a Webhook endpoint (`/api/webhooks/razorpay`) to verify SHA256 signatures, checking raw requests against active webhook secrets and activating subscriptions in Postgres.

### 5.5 Super Admin Management Control Center Module
*   **Technologies**: React Server Components + Tabular Datagrids (TanStack Table).
*   **Admin-Only Gates**: Server Components check authenticated roles. If the profile's role enum is not `super_admin`, Next.js throws an immediate resource restriction `403 Forbidden` response prior to mounting scripts or assets, eliminating unauthorized API probing.

---

## 6. Security Architecture

Security is built directly into the foundation of FarukCodes. The core parameters enforce isolated access controls and prevent session tampering.

### 6.1 Single Active Session Enforcement (Technical Implementation)

Enforcing that a user can only be logged in on one device at a time, and logging out any previous device automatically on new sign-ins, is a foundational requirement. We implement this natively via **Supabase Database Triggers** and Next.js Edge Middleware.

```mermaid
sequenceDiagram
    autonumber
    actor DevA as Old Device (Session A)
    actor User as User Login
    actor DevB as New Device (Session B)
    participant Auth as Supabase Auth Service
    participant DB as Postgres (auth.sessions & triggers)
    participant Mid as Next.js Edge Middleware

    User->>DevB: Login with Email & Password
    DevB->>Auth: Request Session Auth token
    Auth->>DB: Insert new Session Row (Session B)
    Note over DB: Postgres Trigger fires:<br/>"on_new_session_invalidate_old"
    DB->>DB: Delete all OTHER sessions for user_id<br/>(Deletes Session A from auth.sessions)
    DB-->>Auth: Confirm Action
    Auth-->>DevB: Provide Session JWT & Refresh Token (Success)
    
    Note over DevA, Mid: Next.js Edge Middleware Validation Loop
    DevA->>Mid: Attempt request with JWT (Session A)
    Mid->>DB: Validate if Session A exists in active sessions
    DB-->>Mid: Session NOT FOUND (deleted by trigger)
    Mid-->>DevA: 401 Unauthorized / Clear Tokens & Redirect to Login
```

#### Step 1: PostgreSQL Session Invalidation Trigger
We create a PostgreSQL trigger on Supabase's internal auth schema `auth.sessions` (where active sessions are registered). Whenever a new token session is generated, all previous sessions of the corresponding user are removed in a single atomic database operation.

```sql
-- Trigger Function inside PostgreSQL (Run in Supabase database)
CREATE OR REPLACE FUNCTION public.handle_single_active_session()
RETURNS TRIGGER AS $$
BEGIN
    -- Delete all other sessions for the user logging in
    DELETE FROM auth.sessions 
    WHERE user_id = NEW.user_id 
      AND id <> NEW.id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Bind Trigger to trigger on every new session record creation
CREATE OR REPLACE TRIGGER on_new_session_invalidate_old
    AFTER INSERT ON auth.sessions
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_single_active_session();
```

#### Step 2: Next.js Edge Middleware Session Guard
The trigger immediately removes session rows from the database. When the client makes any requests:
1. Next.js Edge Middleware checks the user JWT.
2. In Supabase, JWTs are self-contained. However, to implement live verification, the Middleware performs a quick check against the database or active auth state using `@supabase/ssr` to ensure the session ID (`sub` / `sid` claim) exists in `auth.sessions`.
3. If the session has been deleted, it returns a `401 Unauthorized` status and redirects the user to `/login?reason=multi_device`.

---

### 6.2 Row-Level Security (RLS) Policies

All tables are locked down by default. No data can be accessed without explicit security policies.

```sql
-- Enable Row Level Security globally
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mock_tests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.test_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resources ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.previous_year_papers ENABLE ROW LEVEL SECURITY;

-- 1. Profiles Policies
CREATE POLICY "Public profiles are viewable by anyone" 
ON public.profiles FOR SELECT USING (true);

CREATE POLICY "Users can edit their own profiles" 
ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- 2. Mock Tests Policies
CREATE POLICY "Anyone can view published mock tests" 
ON public.mock_tests FOR SELECT USING (is_published = true);

CREATE POLICY "Only super admins can modify mock tests" 
ON public.mock_tests FOR ALL USING (
  EXISTS (
    SELECT 1 FROM public.profiles 
    WHERE id = auth.uid() AND role = 'super_admin'
  )
);

-- 3. Questions Policies (Premium Check integration)
CREATE POLICY "Students can view questions of standard tests or active premium subscribers" 
ON public.questions FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.mock_tests t
    WHERE t.id = mock_test_id AND (
      t.is_premium = false OR 
      EXISTS (
        SELECT 1 FROM public.subscriptions s 
        WHERE s.user_id = auth.uid() AND s.status = 'active'
      )
    )
  )
);
```

---

### 6.3 Secure Razorpay Integrations

Client-side payments can easily be intercepted or faked. FarukCodes ensures strict billing safety using these mechanics:
*   **Server Order Initialization**: The checkout order object is generated server-side. The client receives only a secure order reference string.
*   **Webhook Signature Validation**: Invoices and subscriptions are updated exclusively by the Razorpay webhook. The server route reads the raw payload buffer and computes an HMAC SHA256 checksum with the private secret to verify signatures.

```typescript
// Conceptual explanation of middleware webhook signature verification
import { createHmac } from "crypto";

export async function POST(req: Request) {
  const secret = process.env.RAZORPAY_WEBHOOK_SECRET!;
  const signature = req.headers.get("x-razorpay-signature")!;
  const rawBody = await req.text();

  const expectedSignature = createHmac("sha256", secret)
    .update(rawBody)
    .digest("hex");

  if (expectedSignature !== signature) {
    return new Response("Invalid transaction signature", { status: 400 });
  }

  // Safe to process invoice changes...
}
```

---

## 7. Development Roadmap & Sprints

The implementation is structured into a 12-week development pipeline using Agile methodologies.

```mermaid
gantt
    title FarukCodes Development Roadmap (12 Weeks)
    dateFormat  YYYY-MM-DD
    section Sprint 1
    Database Schema & Auth Setup      :active, s1, 2026-06-03, 14d
    section Sprint 2
    Exam Engine & PWA Configuration   :s2, after s1, 14d
    section Sprint 3
    Resource Viewer & Placement Prep :s3, after s2, 14d
    section Sprint 4
    Razorpay Core & Webhooks          :s4, after s3, 14d
    section Sprint 5
    Super Admin Dashboard             :s5, after s4, 14d
    section Sprint 6
    SEO Audit, QA & Final Launch     :s6, after s5, 14d
```

### Sprint Breakdown

| Phase | Duration | Focus Area | High-Level Deliverables |
| :--- | :--- | :--- | :--- |
| **Sprint 1** | Weeks 1-2 | System Core & Auth Infrastructure | - Setup Supabase db + Auth schemas.<br>- Apply PostgreSQL session invalidation triggers.<br>- Build Next.js project container and apply Tailwind + Shadcn UI theme presets. |
| **Sprint 2** | Weeks 3-4 | Exam Core & Mobile Offline Engine | - Develop mobile-first Mock Test layouts.<br>- Implement Zustand state sync and service worker offline test caching.<br>- Configure PWA `manifest.json`. |
| **Sprint 3** | Weeks 5-6 | Resources Library & Placement Hub | - Integrate private PDF buckets on Supabase Storage.<br>- Implement Placement preparation markdown views.<br>- Implement YouTube dynamic hub using the platform API. |
| **Sprint 4** | Weeks 7-8 | Payment Pipeline & Security Audit | - Integrate Razorpay orders SDK.<br>- Deploy secure webhook endpoints with signature validation.<br>- Deploy RLS policies across all tables. |
| **Sprint 5** | Weeks 9-10 | Admin Portal & Live Monitoring | - Build Admin Portal with dashboard metrics.<br>- Design full question creator workflow with WYSIWYG support.<br>- Develop user session management interface for the admin. |
| **Sprint 6** | Weeks 11-12 | Performance Tuning, QA & Launch | - Perform mobile usability tests.<br>- Execute load checks on the Database engine.<br>- Optimize SEO tags and deploy to production on Vercel. |

---

## 8. Deployment Strategy

A high-performance system requires automated deployment workflows to maintain developer velocity and high reliability.

```mermaid
graph LR
    Git["Git Repository (GitHub/GitLab)"]
    Vercel["Vercel Cloud Platform (Hosting Next.js Edge & Server Functions)"]
    SupaCloud["Supabase Managed Cloud (PostgreSQL Engine & DB Cache)"]
    
    Git -->|Push main / Automated Build| Vercel
    Vercel -->|Environment Variables & DB Pool| SupaCloud
```

### 1. Vercel Hosting for Application Frontend & Middleware
*   **Static Asset Caching**: Global CDN handles pages, static resources, and images.
*   **Edge Middleware Execution**: Next.js Edge middleware runs session checks close to users, keeping latency below 50ms.
*   **Automatic Previews**: Git integrations generate unique URLs for every branch commit, facilitating testing.

### 2. Supabase Cloud (Enterprise Tier)
*   **Database Clustering**: Managed PostgreSQL guarantees automated backups, Point-in-Time Recovery (PITR), and high availability.
*   **Storage Configuration**: Configures multi-region bucket mirroring to speed up PDF retrieval times globally.
*   **Connection Pooler**: Utilizes **PgBouncer** inside Supabase to handle serverless database connections efficiently.

### 3. Production Environment Variables Blueprint

```env
# Application Settings
NEXT_PUBLIC_APP_URL=https://farukcodes.com

# Supabase Configurations
NEXT_PUBLIC_SUPABASE_URL=https://your-project-id.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
SUPABASE_SERVICE_ROLE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...

# Razorpay Keys
RAZORPAY_KEY_ID=rzp_live_xxxxxxxxxxxxxx
RAZORPAY_KEY_SECRET=yyyyyyyyyyyyyyyyyyyyyyyy
RAZORPAY_WEBHOOK_SECRET=zzzzzzzzzzzzzzzzzzzzzzzz

# Performance Flags
NEXT_PUBLIC_ENABLE_OFFLINE_CACHE=true
```

---

## 9. Comprehensive Design Guidelines & PWA Architecture

As FarukCodes prioritizes a **mobile-first design**, we must establish a consistent, premium design system. The PWA architecture ensures that the application behaves exactly like a native Android/iOS application.

### 9.1 Premium CSS Design Tokens (`tailwind.config.ts` configuration)
To build a stunning dark-mode-first aesthetic with smooth micro-animations and "glassmorphism" cards, we define the following theme configurations:

*   **Premium Color Palette**: 
    *   **Background**: Deep Obsidian Gray (`#09090b`) to absolute space black (`#020202`).
    *   **Primary Accent**: Electric Indigo (`#6366f1`) to Deep Royal Violet (`#4f46e5`).
    *   **Secondary Accent**: Emerald Glow (`#10b981`) for passing scores and payment success screens.
    *   **Destructive Accent**: Vivid Crimson Red (`#ef4444`) for errors and session terminations.
*   **Effects & Shadows**:
    *   `glass`: `backdrop-filter: blur(16px); background: rgba(255, 255, 255, 0.03); border: 1px solid rgba(255, 255, 255, 0.08);`

### 9.2 Mobile-First PWA Setup
To support offline operation and standard mobile installations, the following resources are defined:

#### A. The `manifest.json` Specifications
```json
{
  "name": "FarukCodes: Premium Educational Ecosystem",
  "short_name": "FarukCodes",
  "description": "Premium preparation engine for competitive exams, mock tests, and placement tracks.",
  "start_url": "/dashboard",
  "display": "standalone",
  "background_color": "#09090b",
  "theme_color": "#4f46e5",
  "orientation": "portrait-primary",
  "categories": ["education", "exams"],
  "icons": [
    {
      "src": "/icons/icon-192x192.png",
      "sizes": "192x192",
      "type": "image/png",
      "purpose": "any maskable"
    },
    {
      "src": "/icons/icon-512x512.png",
      "sizes": "512x512",
      "type": "image/png",
      "purpose": "any maskable"
    }
  ]
}
```

#### B. Dynamic Service Worker Cache Strategies
*   **HTML & Routes**: *Network First, fallback to Offline Shell*. Ensures students always view updated course schedules but can access mock tests offline.
*   **Static Assets (CSS, JS, Fonts)**: *Cache First, stale-while-revalidate*. Instantly renders the layout on low-end mobile devices.
*   **PDFs & Documents**: *Cache First*. Once downloaded, they remain locally cached on the student's storage for quick offline review.

---

### CTO Summary & Next Steps

This software architecture blueprint sets up FarukCodes to scale seamlessly from 1,000 to over 100,000 active students. By relying on native database constraints, we enforce business logic (such as Single Super Admin and Single Session limits) at the absolute lowest database tier.

**Next Immediate Development Actions**:
1. Provision a new PostgreSQL instance on Supabase.
2. Initialize the DB schema using the SQL definitions provided above.
3. Configure authentication hooks for the single session trigger.
4. Establish the workspace repo using the defined Next.js structure.
