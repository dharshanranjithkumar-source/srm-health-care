-- ============================================================
-- SRM HEALTH CARE — Supabase Database Setup
-- Run this entire script ONCE in:
-- Supabase Dashboard → SQL Editor → New Query → Run
-- ============================================================


-- ------------------------------------------------------------
-- 1. DONORS TABLE
--    Stores all registration data including private fields.
--    Phone numbers are stored here but only exposed publicly
--    when the donor has explicitly consented.
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS donors (
    id                    BIGSERIAL PRIMARY KEY,
    name                  TEXT        NOT NULL,
    blood_group           TEXT        NOT NULL,
    age                   INTEGER     NOT NULL CHECK (age >= 18 AND age <= 65),
    gender                TEXT        NOT NULL,
    phone                 TEXT        NOT NULL,
    branch                TEXT        NOT NULL,
    department            TEXT        NOT NULL,
    year                  TEXT        NOT NULL,
    public_search_consent BOOLEAN     NOT NULL DEFAULT FALSE,
    phone_sharing_consent BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- ------------------------------------------------------------
-- 2. ROW LEVEL SECURITY (RLS)
-- Anonymous users may insert registrations, but may not read or
-- modify rows directly in the raw donors table.
-- ------------------------------------------------------------

ALTER TABLE public.donors ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "allow_public_insert" ON public.donors;
CREATE POLICY "allow_public_insert"
    ON public.donors
    FOR INSERT
    TO anon
    WITH CHECK (true);

DROP POLICY IF EXISTS "block_public_select" ON public.donors;
CREATE POLICY "block_public_select"
    ON public.donors
    FOR SELECT
    TO anon
    USING (false);

-- Supabase exposes tables through the public schema. Explicitly
-- grant the operation needed by the anonymous browser client.
GRANT INSERT ON public.donors TO anon;
GRANT USAGE, SELECT ON SEQUENCE public.donors_id_seq TO anon;


-- ------------------------------------------------------------
-- 3. PUBLIC DONORS VIEW
--    A safe read-only view that:
--    - Only returns donors who consented to public listing
--    - Only exposes phone when phone_sharing_consent is TRUE
--    - Never exposes gender or internal IDs to the public
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW public_donors AS
SELECT
    name,
    blood_group,
    age,
    branch,
    department,
    year,
    phone_sharing_consent,
    CASE
        WHEN phone_sharing_consent = TRUE THEN phone
        ELSE NULL
    END AS phone
FROM donors
WHERE public_search_consent = TRUE;


-- ------------------------------------------------------------
-- 4. GRANT SELECT ON THE VIEW TO ANONYMOUS USERS
--    The view itself is safe — it already filters private data.
--    RLS on the underlying table still blocks direct access.
-- ------------------------------------------------------------

GRANT SELECT ON public_donors TO anon;


-- ------------------------------------------------------------
-- 5. VERIFY SETUP (optional — run separately to check)
-- ------------------------------------------------------------

-- Check table was created:
-- SELECT * FROM donors LIMIT 5;

-- Check view was created:
-- SELECT * FROM public_donors LIMIT 5;

-- Check RLS policies:
-- SELECT * FROM pg_policies WHERE tablename = 'donors';
