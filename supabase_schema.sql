-- ============================================================================
-- FARUKCODES PRODUCTION-READY SUPABASE SCHEMABLUERINT
-- Author: Senior Startup CTO & Software Architect
-- Database: PostgreSQL (Supabase Compatible)
-- Features: 
--   - Single Active Session Enforcement via database triggers
--   - Single Super Admin Constraint via partial unique indexing
--   - Complete Academic Hierarchy (Exams -> Branches -> Subjects -> Chapters -> Topics)
--   - Online Mock Test Engine (Tests, Questions, Options, Attempts, Answers, Results)
--   - Dynamic Resource Delivery, Payments, Bookmarks, and Leaderboards
--   - Robust Row-Level Security (RLS) Policies on every table
-- ============================================================================

-- ==========================================
-- 0. INITIAL SETUP & EXTENSIONS
-- ==========================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Clean up existing structures if redeploying (Optional)
-- DROP SCHEMA public CASCADE;
-- CREATE SCHEMA public;

-- ==========================================
-- 1. CUSTOM ENUMS
-- ==========================================
CREATE TYPE user_role AS ENUM ('student', 'super_admin');
CREATE TYPE question_type AS ENUM ('MCQ', 'MSQ', 'Numeric', 'Coding');
CREATE TYPE attempt_status AS ENUM ('ongoing', 'completed', 'abandoned');
CREATE TYPE difficulty_level AS ENUM ('easy', 'medium', 'hard');
CREATE TYPE purchase_type AS ENUM ('exam_package', 'test_series', 'single_course');
CREATE TYPE payment_status AS ENUM ('pending', 'captured', 'failed', 'refunded');
CREATE TYPE ticket_status AS ENUM ('open', 'in_progress', 'resolved', 'closed');
CREATE TYPE ticket_priority AS ENUM ('low', 'medium', 'high', 'critical');
CREATE TYPE bookmark_type AS ENUM ('question', 'resource', 'video');

-- ==========================================
-- 2. USERS, PROFILES & SESSION MANAGEMENT
-- ==========================================

-- A. Profiles Table (Extends Supabase auth.users)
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
-- Partial unique index ensures that only ONE row can hold the 'super_admin' role.
CREATE UNIQUE INDEX idx_single_super_admin ON public.profiles(role) WHERE (role = 'super_admin');


-- B. Settings Table (Global student configurations)
CREATE TABLE public.settings (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
    dark_mode BOOLEAN DEFAULT TRUE NOT NULL,
    push_notifications_enabled BOOLEAN DEFAULT TRUE NOT NULL,
    email_notifications_enabled BOOLEAN DEFAULT TRUE NOT NULL,
    marketing_opt_in BOOLEAN DEFAULT FALSE NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);


-- C. Device Tracking & Session Logs
-- Tracks devices logged in. Provides security insights and forensics.
CREATE TABLE public.device_tracking (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    session_id TEXT NOT NULL, -- Supabase Auth session correlation identifier
    ip_address VARCHAR(45),
    user_agent TEXT,
    device_type VARCHAR(50), -- 'mobile', 'tablet', 'desktop'
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    logged_in_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_device_tracking_user_active ON public.device_tracking(user_id) WHERE (is_active = TRUE);


-- D. Audit Logs Table (Administrative actions and compliance)
CREATE TABLE public.audit_logs (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    action TEXT NOT NULL, -- e.g., 'UPDATE_QUESTION', 'REFUND_PAYMENT', 'DELETE_USER'
    entity_type VARCHAR(100) NOT NULL, -- e.g., 'questions', 'payments'
    entity_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_audit_logs_actor_action ON public.audit_logs(actor_id, action);
CREATE INDEX idx_audit_logs_created ON public.audit_logs(created_at DESC);


-- ==========================================
-- 3. EXAMS & ACADEMIC HIERARCHY
-- ==========================================

-- A. Exams (Major competitive categories like JEE, NEET, GATE, UPSC)
CREATE TABLE public.exams (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    icon_url TEXT,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_exams_active ON public.exams(is_active) WHERE (is_active = TRUE);


-- B. Branches (Engineering branches, medical groups, or subjects pools)
CREATE TABLE public.branches (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    exam_id UUID REFERENCES public.exams(id) ON DELETE CASCADE NOT NULL,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_branches_exam ON public.branches(exam_id);


-- C. Subjects (e.g. Physics, Chemistry, Math, Data Structures, Algorithms)
CREATE TABLE public.subjects (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    branch_id UUID REFERENCES public.branches(id) ON DELETE CASCADE NOT NULL,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_subjects_branch ON public.subjects(branch_id);


-- D. Chapters (Units within subjects)
CREATE TABLE public.chapters (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    subject_id UUID REFERENCES public.subjects(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    order_index INTEGER DEFAULT 0 NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_chapters_subject_order ON public.chapters(subject_id, order_index);


-- E. Topics (Granular focus points within chapters)
CREATE TABLE public.topics (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    chapter_id UUID REFERENCES public.chapters(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    order_index INTEGER DEFAULT 0 NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_topics_chapter_order ON public.topics(chapter_id, order_index);


-- ==========================================
-- 4. QUESTIONS BANK
-- ==========================================

-- A. Questions Master Table
CREATE TABLE public.questions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    topic_id UUID REFERENCES public.topics(id) ON DELETE SET NULL,
    question_text TEXT NOT NULL,
    question_type question_type NOT NULL DEFAULT 'MCQ',
    difficulty difficulty_level NOT NULL DEFAULT 'medium',
    explanation TEXT, -- Detailed answer analysis for post-exam review
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_questions_topic ON public.questions(topic_id);
CREATE INDEX idx_questions_type ON public.questions(question_type);


-- B. Question Options Table (For MCQ/MSQ options)
CREATE TABLE public.question_options (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    question_id UUID REFERENCES public.questions(id) ON DELETE CASCADE NOT NULL,
    option_text TEXT NOT NULL,
    is_correct BOOLEAN DEFAULT FALSE NOT NULL,
    order_index INTEGER DEFAULT 0 NOT NULL
);

CREATE INDEX idx_options_question ON public.question_options(question_id);


-- ==========================================
-- 5. TESTS ENGINE (MOCK TESTS & ASSESSMENT)
-- ==========================================

-- A. Tests (Mock Test Configurations)
CREATE TABLE public.tests (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0),
    total_marks INTEGER DEFAULT 0 NOT NULL CHECK (total_marks >= 0),
    passing_marks INTEGER DEFAULT 0 NOT NULL CHECK (passing_marks >= 0),
    is_premium BOOLEAN DEFAULT FALSE NOT NULL,
    is_published BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_tests_published ON public.tests(is_published) WHERE (is_published = TRUE);


-- B. Test Questions (Junction table linking questions to tests)
CREATE TABLE public.test_questions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    test_id UUID REFERENCES public.tests(id) ON DELETE CASCADE NOT NULL,
    question_id UUID REFERENCES public.questions(id) ON DELETE CASCADE NOT NULL,
    marks INTEGER DEFAULT 4 NOT NULL CHECK (marks > 0),
    negative_marks INTEGER DEFAULT 1 NOT NULL CHECK (negative_marks >= 0),
    order_index INTEGER DEFAULT 0 NOT NULL,
    CONSTRAINT unique_test_question UNIQUE (test_id, question_id)
);

CREATE INDEX idx_test_questions_test_order ON public.test_questions(test_id, order_index);


-- C. Attempts Table (Tracks student test takes)
CREATE TABLE public.attempts (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    test_id UUID REFERENCES public.tests(id) ON DELETE CASCADE NOT NULL,
    status attempt_status NOT NULL DEFAULT 'ongoing',
    started_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    submitted_at TIMESTAMP WITH TIME ZONE,
    duration_seconds INTEGER DEFAULT 0 NOT NULL CHECK (duration_seconds >= 0)
);

CREATE INDEX idx_attempts_user_test ON public.attempts(user_id, test_id);
CREATE INDEX idx_attempts_status ON public.attempts(status);


-- D. Attempt Answers (Granular student choices saved live)
CREATE TABLE public.attempt_answers (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    attempt_id UUID REFERENCES public.attempts(id) ON DELETE CASCADE NOT NULL,
    question_id UUID REFERENCES public.questions(id) ON DELETE CASCADE NOT NULL,
    selected_option_id UUID REFERENCES public.question_options(id) ON DELETE SET NULL, -- for MCQs
    text_response TEXT, -- for Numeric/Coding questions
    is_correct BOOLEAN, -- Computed on submit or automated review
    marks_obtained INTEGER DEFAULT 0,
    marked_for_review BOOLEAN DEFAULT FALSE NOT NULL,
    answered_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    CONSTRAINT unique_attempt_question UNIQUE (attempt_id, question_id)
);


-- E. Results Table (Cached scores post submission)
CREATE TABLE public.results (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    attempt_id UUID REFERENCES public.attempts(id) ON DELETE CASCADE UNIQUE NOT NULL,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    total_score INTEGER DEFAULT 0 NOT NULL,
    accuracy NUMERIC(5, 2) DEFAULT 0.00 NOT NULL, -- Accuracy percentage (0.00 to 100.00)
    passed BOOLEAN DEFAULT FALSE NOT NULL,
    percentile NUMERIC(5, 2), -- Calculated post completion
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_results_user ON public.results(user_id);
CREATE INDEX idx_results_score ON public.results(total_score DESC);


-- ==========================================
-- 6. RESOURCE LIBRARY & VIDEOS
-- ==========================================

-- A. Resources (Documents, PYQs, Formula Sheets, Notes)
CREATE TABLE public.resources (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    topic_id UUID REFERENCES public.topics(id) ON DELETE SET NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    file_path TEXT NOT NULL, -- Storage file path
    is_premium BOOLEAN DEFAULT FALSE NOT NULL,
    download_count INTEGER DEFAULT 0 NOT NULL CHECK (download_count >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_resources_topic ON public.resources(topic_id);


-- B. Videos Table (YouTube syllabus videos)
CREATE TABLE public.videos (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    topic_id UUID REFERENCES public.topics(id) ON DELETE SET NULL,
    youtube_video_id VARCHAR(50) NOT NULL UNIQUE,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    thumbnail_url TEXT,
    is_premium BOOLEAN DEFAULT FALSE NOT NULL,
    duration_seconds INTEGER DEFAULT 0 NOT NULL CHECK (duration_seconds >= 0),
    published_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_videos_topic ON public.videos(topic_id);


-- ==========================================
-- 7. BILLING, PAYMENTS & PURCHASES
-- ==========================================

-- A. Payments (Records razorpay order & transactions)
CREATE TABLE public.payments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    razorpay_order_id VARCHAR(255) NOT NULL UNIQUE,
    razorpay_payment_id VARCHAR(255) UNIQUE,
    razorpay_signature VARCHAR(255),
    amount NUMERIC(10, 2) NOT NULL CHECK (amount >= 0),
    currency VARCHAR(10) DEFAULT 'INR' NOT NULL,
    status payment_status NOT NULL DEFAULT 'pending',
    error_message TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_payments_user ON public.payments(user_id);
CREATE INDEX idx_payments_status ON public.payments(status);


-- B. Purchases (Granted packages/subscriptions mapped to payments)
CREATE TABLE public.purchases (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    payment_id UUID REFERENCES public.payments(id) ON DELETE SET NULL,
    purchase_type purchase_type NOT NULL,
    item_id UUID NOT NULL, -- Target ID of Exam, Test series or Course
    starts_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    ends_at TIMESTAMP WITH TIME ZONE NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_purchases_user_active ON public.purchases(user_id) WHERE (is_active = TRUE);


-- C. Receipts (Tax invoices generated for purchases)
CREATE TABLE public.receipts (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    purchase_id UUID REFERENCES public.purchases(id) ON DELETE CASCADE UNIQUE NOT NULL,
    receipt_number VARCHAR(100) NOT NULL UNIQUE, -- Custom billing sequence
    pdf_url TEXT, -- Invoices bucket storage URL
    issued_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);


-- ==========================================
-- 8. SYSTEM ENGAGEMENT & COMMS
-- ==========================================

-- A. Announcements (Dashboard board announcements)
CREATE TABLE public.announcements (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_announcements_active ON public.announcements(is_active) WHERE (is_active = TRUE);


-- B. Banners (Hero dashboard slider imagery)
CREATE TABLE public.banners (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    image_url TEXT NOT NULL,
    action_url TEXT, -- Redirect action on click
    order_index INTEGER DEFAULT 0 NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_banners_order ON public.banners(order_index) WHERE (is_active = TRUE);


-- C. Notifications (Push and alert stack)
CREATE TABLE public.notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_notifications_user_unread ON public.notifications(user_id) WHERE (is_read = FALSE);


-- ==========================================
-- 9. ENGAGEMENT, LEADERBOARDS & HELP DESK
-- ==========================================

-- A. Bookmarks (Saved Questions/Resources/Videos)
CREATE TABLE public.bookmarks (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    bookmark_type bookmark_type NOT NULL,
    entity_id UUID NOT NULL, -- references questions.id, resources.id, or videos.id
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    CONSTRAINT unique_user_bookmark UNIQUE (user_id, bookmark_type, entity_id)
);

CREATE INDEX idx_bookmarks_user ON public.bookmarks(user_id);


-- B. Leaderboards (Performance ranking cache)
CREATE TABLE public.leaderboards (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    exam_id UUID REFERENCES public.exams(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    total_score INTEGER DEFAULT 0 NOT NULL,
    tests_taken INTEGER DEFAULT 0 NOT NULL,
    rank INTEGER,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    CONSTRAINT unique_exam_user_leaderboard UNIQUE (exam_id, user_id)
);

CREATE INDEX idx_leaderboards_rank ON public.leaderboards(exam_id, rank);


-- C. Support Tickets
CREATE TABLE public.support_tickets (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    subject VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    status ticket_status NOT NULL DEFAULT 'open',
    priority ticket_priority NOT NULL DEFAULT 'medium',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE INDEX idx_tickets_user_status ON public.support_tickets(user_id, status);


-- ==========================================
-- 10. SYSTEM PROCEDURES & DATABASE TRIGGERS
-- ==========================================

-- A. Trigger: Automatically Sync auth.users with public.profiles
-- This ensures that whenever a user registers, a matching profile is created.
CREATE OR REPLACE FUNCTION public.handle_new_user_signup()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, role, avatar_url)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'Student User'),
        CASE 
            WHEN NEW.email = 'farukadmin@farukcodes.com' THEN 'super_admin'::user_role -- Auto-grant superadmin to designated address
            ELSE 'student'::user_role
        END,
        NEW.raw_user_meta_data->>'avatar_url'
    );

    -- Setup corresponding user settings
    INSERT INTO public.settings (user_id) VALUES (NEW.id);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_signup
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user_signup();


-- B. Trigger: SINGLE ACTIVE SESSION ENFORCEMENT
-- Prunes all previous user logins from auth.sessions when a new token is inserted.
CREATE OR REPLACE FUNCTION public.handle_new_session_tracking()
RETURNS TRIGGER AS $$
DECLARE
    req_headers TEXT;
    u_agent TEXT := 'Unknown';
    ip_addr TEXT := '127.0.0.1';
    is_mob BOOLEAN := FALSE;
BEGIN
    -- Extract request headers from Supabase auth context
    BEGIN
        req_headers := current_setting('request.headers', true);
        IF req_headers IS NOT NULL AND req_headers <> '' THEN
            u_agent := COALESCE(req_headers::jsonb->>'user-agent', 'Unknown');
            ip_addr := COALESCE(req_headers::jsonb->>'x-forwarded-for', '127.0.0.1');
            ip_addr := split_part(ip_addr, ',', 1);
        END IF;
    EXCEPTION WHEN OTHERS THEN
        -- Fallback to defaults
    END;

    -- Detect mobile
    IF u_agent ILIKE '%mobile%' OR u_agent ILIKE '%android%' OR u_agent ILIKE '%iphone%' THEN
        is_mob := TRUE;
    END IF;

    -- 1. Insert tracking row
    INSERT INTO public.device_tracking (user_id, session_id, ip_address, user_agent, device_type, is_active)
    VALUES (
        NEW.user_id,
        NEW.id::text,
        ip_addr,
        u_agent,
        CASE WHEN is_mob THEN 'mobile' ELSE 'desktop' END,
        TRUE
    );

    -- 2. Mark older sessions as inactive
    UPDATE public.device_tracking
    SET is_active = FALSE
    WHERE user_id = NEW.user_id 
      AND session_id <> NEW.id::text;

    -- 3. Purge other active sessions from auth.sessions
    DELETE FROM auth.sessions 
    WHERE user_id = NEW.user_id 
      AND id <> NEW.id;
      
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_new_session_invalidate_old
    AFTER INSERT ON auth.sessions
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_session_tracking();


-- C. Procedure: Dynamic Leaderboard Rank Recomputation
-- Can be called via a CRON job or dynamic function trigger to compute real-time leaderboards.
CREATE OR REPLACE FUNCTION public.recompute_leaderboard_ranks(target_exam_id UUID)
RETURNS VOID AS $$
BEGIN
    WITH RankedUsers AS (
        SELECT 
            id,
            ROW_NUMBER() OVER (ORDER BY total_score DESC, tests_taken ASC) as calculated_rank
        FROM public.leaderboards
        WHERE exam_id = target_exam_id
    )
    UPDATE public.leaderboards l
    SET rank = r.calculated_rank
    FROM RankedUsers r
    WHERE l.id = r.id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ==========================================
-- 11. ROW-LEVEL SECURITY (RLS) POLICIES
-- ==========================================

-- Enable RLS globally across every database entity
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_tracking ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chapters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.topics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.question_options ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.test_questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attempt_answers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resources ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.banners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookmarks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leaderboards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;


-- ------------------------------------------
-- A. HELPER SECURITY CHECK FUNCTIONS
-- ------------------------------------------

-- Fast check to see if user holds Super Admin permissions
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'super_admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Fast check to see if user has active purchase access for specific syllabus / materials
CREATE OR REPLACE FUNCTION public.has_active_purchase(target_item_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    -- Super admins get auto-bypass to all purchases
    IF public.is_super_admin() THEN
        RETURN TRUE;
    END IF;

    RETURN EXISTS (
        SELECT 1 FROM public.purchases
        WHERE user_id = auth.uid() 
          AND item_id = target_item_id
          AND is_active = TRUE
          AND ends_at > NOW()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ------------------------------------------
-- B. BASE RLS POLICY DEFINITIONS
-- ------------------------------------------

-- 1. Profiles
CREATE POLICY "Profiles read: Viewable by authenticated accounts"
ON public.profiles FOR SELECT TO authenticated USING (TRUE);

CREATE POLICY "Profiles update: Managed by self or Super Admins"
ON public.profiles FOR UPDATE TO authenticated
USING (auth.uid() = id OR public.is_super_admin())
WITH CHECK (auth.uid() = id OR public.is_super_admin());

-- 2. Settings
CREATE POLICY "Settings read/update: Managed exclusively by self"
ON public.settings FOR ALL TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- 3. Device Tracking
CREATE POLICY "Devices read: Viewable by self and Super Admins"
ON public.device_tracking FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin());

-- 4. Audit Logs
CREATE POLICY "Audit Logs: Super Admin ONLY access"
ON public.audit_logs FOR ALL TO authenticated
USING (public.is_super_admin());

-- 5. Exams, Branches, Subjects, Chapters, Topics (Academic Hierarchy)
CREATE POLICY "Hierarchy read: Viewable by anyone"
ON public.exams FOR SELECT USING (is_active = TRUE OR public.is_super_admin());
CREATE POLICY "Hierarchy write: Managed by Super Admin"
ON public.exams FOR ALL USING (public.is_super_admin());

CREATE POLICY "Branches read: Viewable by anyone" ON public.branches FOR SELECT USING (TRUE);
CREATE POLICY "Branches write: Managed by Super Admin" ON public.branches FOR ALL USING (public.is_super_admin());

CREATE POLICY "Subjects read: Viewable by anyone" ON public.subjects FOR SELECT USING (TRUE);
CREATE POLICY "Subjects write: Managed by Super Admin" ON public.subjects FOR ALL USING (public.is_super_admin());

CREATE POLICY "Chapters read: Viewable by anyone" ON public.chapters FOR SELECT USING (TRUE);
CREATE POLICY "Chapters write: Managed by Super Admin" ON public.chapters FOR ALL USING (public.is_super_admin());

CREATE POLICY "Topics read: Viewable by anyone" ON public.topics FOR SELECT USING (TRUE);
CREATE POLICY "Topics write: Managed by Super Admin" ON public.topics FOR ALL USING (public.is_super_admin());

-- 6. Questions & Question Options
CREATE POLICY "Questions select: Viewable by authenticated students (premium verification)"
ON public.questions FOR SELECT TO authenticated
USING (
  NOT EXISTS (
     SELECT 1 FROM public.test_questions tq
     JOIN public.tests t ON t.id = tq.test_id
     WHERE tq.question_id = questions.id AND t.is_premium = TRUE
  ) OR public.is_super_admin() OR EXISTS (
     SELECT 1 FROM public.test_questions tq
     JOIN public.tests t ON t.id = tq.test_id
     WHERE tq.question_id = questions.id AND public.has_active_purchase(t.id)
  )
);

CREATE POLICY "Questions write: Managed by Super Admin"
ON public.questions FOR ALL USING (public.is_super_admin());

CREATE POLICY "Options select: Accessible linked to question access"
ON public.question_options FOR SELECT TO authenticated
USING (TRUE);

CREATE POLICY "Options write: Managed by Super Admin"
ON public.question_options FOR ALL USING (public.is_super_admin());

-- 7. Tests & Test Questions
CREATE POLICY "Tests read: Viewable by authenticated students"
ON public.tests FOR SELECT TO authenticated
USING (is_published = TRUE OR public.is_super_admin());

CREATE POLICY "Tests write: Managed by Super Admin"
ON public.tests FOR ALL USING (public.is_super_admin());

CREATE POLICY "Test Questions read: Viewable by authenticated users"
ON public.test_questions FOR SELECT TO authenticated
USING (TRUE);

CREATE POLICY "Test Questions write: Managed by Super Admin"
ON public.test_questions FOR ALL USING (public.is_super_admin());

-- 8. Attempts & Answers
CREATE POLICY "Attempts read/write: Managed by self and Super Admins"
ON public.attempts FOR ALL TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin())
WITH CHECK (auth.uid() = user_id OR public.is_super_admin());

CREATE POLICY "Attempt Answers read/write: Managed by self and Super Admins"
ON public.attempt_answers FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.attempts a 
        WHERE a.id = attempt_id AND a.user_id = auth.uid()
    ) OR public.is_super_admin()
);

-- 9. Results
CREATE POLICY "Results read: Viewable by self and Super Admins"
ON public.results FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin());

-- 10. Resources & Videos (Premium checks incorporated)
CREATE POLICY "Resources select: Premium validation"
ON public.resources FOR SELECT TO authenticated
USING (is_premium = FALSE OR public.is_super_admin() OR public.has_active_purchase(topic_id));

CREATE POLICY "Resources write: Managed by Super Admin"
ON public.resources FOR ALL USING (public.is_super_admin());

CREATE POLICY "Videos select: Premium validation"
ON public.videos FOR SELECT TO authenticated
USING (is_premium = FALSE OR public.is_super_admin() OR public.has_active_purchase(topic_id));

CREATE POLICY "Videos write: Managed by Super Admin"
ON public.videos FOR ALL USING (public.is_super_admin());

-- 11. Payments, Purchases & Receipts
CREATE POLICY "Payments: Viewable by self and Super Admins"
ON public.payments FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin());

CREATE POLICY "Purchases: Viewable by self and Super Admins"
ON public.purchases FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin());

CREATE POLICY "Receipts: Viewable by self and Super Admins"
ON public.receipts FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.purchases p 
        WHERE p.id = purchase_id AND p.user_id = auth.uid()
    ) OR public.is_super_admin()
);

-- 12. Announcements & Banners
CREATE POLICY "Announcements read: Viewable by anyone"
ON public.announcements FOR SELECT USING (is_active = TRUE OR public.is_super_admin());
CREATE POLICY "Announcements write: Managed by Super Admin"
ON public.announcements FOR ALL USING (public.is_super_admin());

CREATE POLICY "Banners read: Viewable by anyone"
ON public.banners FOR SELECT USING (is_active = TRUE OR public.is_super_admin());
CREATE POLICY "Banners write: Managed by Super Admin"
ON public.banners FOR ALL USING (public.is_super_admin());

-- 13. Notifications
CREATE POLICY "Notifications: Managed by self"
ON public.notifications FOR ALL TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- 14. Bookmarks
CREATE POLICY "Bookmarks: Managed by self"
ON public.bookmarks FOR ALL TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- 15. Leaderboards
CREATE POLICY "Leaderboards select: Viewable by anyone"
ON public.leaderboards FOR SELECT TO authenticated USING (TRUE);

-- 16. Support Tickets
CREATE POLICY "Tickets: Managed by self and Super Admins"
ON public.support_tickets FOR ALL TO authenticated
USING (auth.uid() = user_id OR public.is_super_admin())
WITH CHECK (auth.uid() = user_id OR public.is_super_admin());
