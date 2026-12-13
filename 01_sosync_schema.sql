
-- ============================================================================
-- 01_sosync_schema.sql
-- SOSync Smart Emergency Response System PostgreSQL Schema for Supabase
-- Completely separate from Fee Management.
--
-- Contains 13 entities:
-- 1. sosync_users
-- 2. locations
-- 3. agencies
-- 4. officers
-- 5. medical_facilities
-- 6. hospital_availability
-- 7. ambulances
-- 8. emergencies
-- 9. responses
-- 10. routes
-- 11. notifications
-- 12. status_history
-- 13. hospital_requests
--
-- Run FIRST in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ============================================================================
-- 1. SOSYNC USERS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.sosync_users (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) >= 2),
  phone TEXT,
  email TEXT UNIQUE NOT NULL,
  role TEXT NOT NULL DEFAULT 'citizen'
    CHECK (role IN ('citizen', 'dispatcher', 'responder', 'police', 'hospital', 'admin')),
  approval_status TEXT NOT NULL DEFAULT 'approved'
    CHECK (approval_status IN ('approved', 'pending', 'rejected')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 2. LOCATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.locations (
  location_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  address TEXT NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  area TEXT NOT NULL,
  city TEXT NOT NULL DEFAULT 'Chandigarh',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT locations_latitude_valid
    CHECK (latitude BETWEEN -90 AND 90),

  CONSTRAINT locations_longitude_valid
    CHECK (longitude BETWEEN -180 AND 180)
);

-- ============================================================================
-- 3. AGENCIES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.agencies (
  agency_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  contact_number TEXT,
  location TEXT NOT NULL,
  location_id UUID REFERENCES public.locations(location_id) ON DELETE SET NULL,
  type TEXT NOT NULL
    CHECK (type IN ('Police', 'Fire', 'Ambulance', 'Command', 'Other')),
  status TEXT NOT NULL DEFAULT 'Alert Ready',
  units_available INTEGER NOT NULL DEFAULT 0 CHECK (units_available >= 0),
  personnel_count INTEGER NOT NULL DEFAULT 0 CHECK (personnel_count >= 0),
  active_case TEXT DEFAULT '',
  destination TEXT DEFAULT '',
  eta TEXT DEFAULT '--',
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT agencies_latitude_valid
    CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),

  CONSTRAINT agencies_longitude_valid
    CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
);

-- ============================================================================
-- 4. MEDICAL FACILITIES
-- Hospital visibility is controlled by RLS in File 02.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.medical_facilities (
  hospital_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'Hospital'
    CHECK (type IN ('Hospital', 'Trauma Center', 'Specialty')),
  address TEXT NOT NULL,
  sector TEXT NOT NULL,
  phone TEXT,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  location_id UUID REFERENCES public.locations(location_id) ON DELETE SET NULL,
  availability TEXT NOT NULL DEFAULT 'Available'
    CHECK (availability IN ('Available', 'Limited', 'Full')),
  rating NUMERIC(2, 1) NOT NULL DEFAULT 4.5
    CHECK (rating >= 0 AND rating <= 5),
  distance_label TEXT DEFAULT '',
  specialties TEXT[] NOT NULL DEFAULT '{}',
  image_url TEXT,
  image_caption TEXT NOT NULL DEFAULT
    'Illustrative hospital visual (not an actual photograph)',
  manager_user_id UUID REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT medical_facilities_latitude_valid
    CHECK (latitude BETWEEN -90 AND 90),

  CONSTRAINT medical_facilities_longitude_valid
    CHECK (longitude BETWEEN -180 AND 180)
);

-- ============================================================================
-- 5. OFFICERS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.officers (
  officer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  name TEXT NOT NULL CHECK (char_length(trim(name)) >= 2),
  badge_id TEXT UNIQUE NOT NULL CHECK (char_length(trim(badge_id)) >= 3),
  email TEXT UNIQUE,
  phone TEXT,
  rank TEXT NOT NULL DEFAULT 'Duty Officer',
  requested_role TEXT NOT NULL DEFAULT 'responder'
    CHECK (requested_role IN ('dispatcher', 'responder', 'police', 'hospital')),
  agency_id UUID REFERENCES public.agencies(agency_id) ON DELETE SET NULL,
  hospital_id UUID REFERENCES public.medical_facilities(hospital_id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'Available'
    CHECK (status IN ('Available', 'Busy', 'Off Duty')),
  approval_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (approval_status IN ('pending', 'approved', 'rejected')),
  reviewed_by UUID REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 6. HOSPITAL AVAILABILITY
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.hospital_availability (
  availability_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  hospital_id UUID NOT NULL
    REFERENCES public.medical_facilities(hospital_id) ON DELETE CASCADE,
  bed_count INTEGER NOT NULL DEFAULT 0 CHECK (bed_count >= 0),
  total_beds INTEGER NOT NULL DEFAULT 0 CHECK (total_beds >= 0),
  icu_beds INTEGER NOT NULL DEFAULT 0 CHECK (icu_beds >= 0),
  doctors_on_duty INTEGER NOT NULL DEFAULT 0 CHECK (doctors_on_duty >= 0),
  occupancy_pct INTEGER NOT NULL DEFAULT 0
    CHECK (occupancy_pct BETWEEN 0 AND 100),
  equipment TEXT[] NOT NULL DEFAULT '{}',
  last_updated TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT hospital_availability_beds_valid
    CHECK (bed_count <= total_beds)
);

-- ============================================================================
-- 7. AMBULANCES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.ambulances (
  ambulance_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  hospital_id UUID REFERENCES public.medical_facilities(hospital_id) ON DELETE SET NULL,
  agency_id UUID REFERENCES public.agencies(agency_id) ON DELETE SET NULL,
  vehicle_number TEXT UNIQUE NOT NULL,
  type TEXT NOT NULL DEFAULT 'Basic'
    CHECK (
      type IN (
        'Basic',
        'Advanced',
        'ICU Trauma Van',
        'Basic Life Support',
        'Advanced Cardiac Unit',
        'Neonatal Ambulance'
      )
    ),
  status TEXT NOT NULL DEFAULT 'Available'
    CHECK (status IN ('Available', 'Busy', 'On Route', 'Maintenance')),
  driver_name TEXT,
  driver_phone TEXT,
  sector TEXT,
  destination TEXT DEFAULT 'Standby Hub',
  eta TEXT DEFAULT '--',
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  assigned_officer_id UUID
    REFERENCES public.officers(officer_id) ON DELETE SET NULL,
  assigned_emergency_id UUID,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT ambulances_latitude_valid
    CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),

  CONSTRAINT ambulances_longitude_valid
    CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
);

-- ============================================================================
-- 8. EMERGENCIES
-- Anonymous emergency reporting is supported through the secure RPC below.
-- Anonymous users are NOT given direct SELECT access by this schema.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.emergencies (
  emergency_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  user_id UUID REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  location_id UUID REFERENCES public.locations(location_id) ON DELETE SET NULL,
  assigned_agency_id UUID REFERENCES public.agencies(agency_id) ON DELETE SET NULL,
  required_hospital_id UUID
    REFERENCES public.medical_facilities(hospital_id) ON DELETE SET NULL,
  reporter_name TEXT NOT NULL,
  reporter_phone TEXT NOT NULL,
  type TEXT NOT NULL,
  priority TEXT NOT NULL DEFAULT 'High'
    CHECK (priority IN ('Low', 'Medium', 'High', 'Critical')),
  description TEXT NOT NULL,
  address TEXT DEFAULT '',
  sector TEXT NOT NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  status TEXT NOT NULL DEFAULT 'Open'
    CHECK (
      status IN (
        'Open',
        'In Progress',
        'Responder On Route',
        'Responder Arrived',
        'Resolved'
      )
    ),
  assigned_ambulance_code TEXT,
  assigned_police_code TEXT,
  nearest_hospital_name TEXT,
  response_time TEXT DEFAULT 'Pending',
  reported_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT emergencies_latitude_valid
    CHECK (latitude BETWEEN -90 AND 90),

  CONSTRAINT emergencies_longitude_valid
    CHECK (longitude BETWEEN -180 AND 180)
);

-- Add the ambulance -> emergency foreign key after both tables exist.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'fk_ambulances_assigned_emergency'
      AND conrelid = 'public.ambulances'::regclass
  ) THEN
    ALTER TABLE public.ambulances
      ADD CONSTRAINT fk_ambulances_assigned_emergency
      FOREIGN KEY (assigned_emergency_id)
      REFERENCES public.emergencies(emergency_id)
      ON DELETE SET NULL;
  END IF;
END;
$$;

-- ============================================================================
-- 9. RESPONSES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.responses (
  response_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL
    REFERENCES public.emergencies(emergency_id) ON DELETE CASCADE,
  agency_id UUID REFERENCES public.agencies(agency_id) ON DELETE SET NULL,
  officer_id UUID REFERENCES public.officers(officer_id) ON DELETE SET NULL,
  ambulance_id UUID REFERENCES public.ambulances(ambulance_id) ON DELETE SET NULL,
  location_id UUID REFERENCES public.locations(location_id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'Dispatched'
    CHECK (status IN ('Dispatched', 'On Route', 'Arrived', 'Completed', 'Cancelled')),
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 10. ROUTES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.routes (
  route_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  response_id UUID REFERENCES public.responses(response_id) ON DELETE CASCADE,
  emergency_id UUID NOT NULL
    REFERENCES public.emergencies(emergency_id) ON DELETE CASCADE,
  ambulance_id UUID REFERENCES public.ambulances(ambulance_id) ON DELETE SET NULL,
  start_latitude DOUBLE PRECISION NOT NULL,
  start_longitude DOUBLE PRECISION NOT NULL,
  end_latitude DOUBLE PRECISION NOT NULL,
  end_longitude DOUBLE PRECISION NOT NULL,
  distance_km NUMERIC(6, 2) NOT NULL DEFAULT 0 CHECK (distance_km >= 0),
  estimated_time TEXT NOT NULL DEFAULT '--',
  is_simulated BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT routes_start_latitude_valid
    CHECK (start_latitude BETWEEN -90 AND 90),

  CONSTRAINT routes_start_longitude_valid
    CHECK (start_longitude BETWEEN -180 AND 180),

  CONSTRAINT routes_end_latitude_valid
    CHECK (end_latitude BETWEEN -90 AND 90),

  CONSTRAINT routes_end_longitude_valid
    CHECK (end_longitude BETWEEN -180 AND 180)
);

-- ============================================================================
-- 11. NOTIFICATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.notifications (
  notification_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.sosync_users(user_id) ON DELETE CASCADE,
  emergency_id UUID REFERENCES public.emergencies(emergency_id) ON DELETE CASCADE,
  target_role TEXT,
  message TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'info'
    CHECK (type IN ('info', 'success', 'warning', 'error', 'call')),
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 12. STATUS HISTORY
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.status_history (
  history_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL
    REFERENCES public.emergencies(emergency_id) ON DELETE CASCADE,
  changed_by UUID REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  step TEXT NOT NULL,
  status TEXT NOT NULL,
  note TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 13. HOSPITAL REQUESTS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.hospital_requests (
  request_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  emergency_id UUID REFERENCES public.emergencies(emergency_id) ON DELETE SET NULL,
  hospital_id UUID NOT NULL
    REFERENCES public.medical_facilities(hospital_id) ON DELETE CASCADE,
  requester_id UUID NOT NULL
    REFERENCES public.sosync_users(user_id) ON DELETE CASCADE,
  reviewed_by UUID REFERENCES public.sosync_users(user_id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'Pending'
    CHECK (status IN ('Pending', 'Requested', 'Confirmed', 'Declined', 'Cancelled')),
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_sosync_users_role
  ON public.sosync_users(role);

CREATE INDEX IF NOT EXISTS idx_agencies_type
  ON public.agencies(type);

CREATE INDEX IF NOT EXISTS idx_officers_agency_id
  ON public.officers(agency_id);

CREATE INDEX IF NOT EXISTS idx_officers_hospital_id
  ON public.officers(hospital_id);

CREATE INDEX IF NOT EXISTS idx_officers_approval
  ON public.officers(approval_status);

CREATE INDEX IF NOT EXISTS idx_medical_facilities_sector
  ON public.medical_facilities(sector);

CREATE INDEX IF NOT EXISTS idx_medical_facilities_manager
  ON public.medical_facilities(manager_user_id);

CREATE INDEX IF NOT EXISTS idx_hospital_avail_hospital_id
  ON public.hospital_availability(hospital_id, last_updated DESC);

CREATE INDEX IF NOT EXISTS idx_ambulances_status
  ON public.ambulances(status);

CREATE INDEX IF NOT EXISTS idx_ambulances_hospital_id
  ON public.ambulances(hospital_id);

CREATE INDEX IF NOT EXISTS idx_emergencies_user_id
  ON public.emergencies(user_id);

CREATE INDEX IF NOT EXISTS idx_emergencies_status
  ON public.emergencies(status);

CREATE INDEX IF NOT EXISTS idx_emergencies_priority
  ON public.emergencies(priority);

CREATE INDEX IF NOT EXISTS idx_emergencies_reported_at
  ON public.emergencies(reported_at DESC);

CREATE INDEX IF NOT EXISTS idx_responses_emergency_id
  ON public.responses(emergency_id);

CREATE INDEX IF NOT EXISTS idx_responses_officer_id
  ON public.responses(officer_id);

CREATE INDEX IF NOT EXISTS idx_routes_emergency_id
  ON public.routes(emergency_id);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id
  ON public.notifications(user_id);

CREATE INDEX IF NOT EXISTS idx_notifications_created_at
  ON public.notifications(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_status_history_emergency_id
  ON public.status_history(emergency_id, created_at ASC);

CREATE INDEX IF NOT EXISTS idx_hospital_requests_requester
  ON public.hospital_requests(requester_id);

CREATE INDEX IF NOT EXISTS idx_hospital_requests_hospital
  ON public.hospital_requests(hospital_id);

-- ============================================================================
-- UPDATED_AT FUNCTION AND TRIGGERS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.sosync_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sosync_users_updated_at ON public.sosync_users;
CREATE TRIGGER trg_sosync_users_updated_at
  BEFORE UPDATE ON public.sosync_users
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_agencies_updated_at ON public.agencies;
CREATE TRIGGER trg_agencies_updated_at
  BEFORE UPDATE ON public.agencies
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_officers_updated_at ON public.officers;
CREATE TRIGGER trg_officers_updated_at
  BEFORE UPDATE ON public.officers
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_medical_facilities_updated_at ON public.medical_facilities;
CREATE TRIGGER trg_medical_facilities_updated_at
  BEFORE UPDATE ON public.medical_facilities
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_ambulances_updated_at ON public.ambulances;
CREATE TRIGGER trg_ambulances_updated_at
  BEFORE UPDATE ON public.ambulances
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_emergencies_updated_at ON public.emergencies;
CREATE TRIGGER trg_emergencies_updated_at
  BEFORE UPDATE ON public.emergencies
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_responses_updated_at ON public.responses;
CREATE TRIGGER trg_responses_updated_at
  BEFORE UPDATE ON public.responses
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

DROP TRIGGER IF EXISTS trg_hospital_requests_updated_at ON public.hospital_requests;
CREATE TRIGGER trg_hospital_requests_updated_at
  BEFORE UPDATE ON public.hospital_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.sosync_set_updated_at();

-- ============================================================================
-- HOSPITAL REQUEST UPDATE GUARD
-- Citizens may only cancel their own Pending / Requested booking.
-- RLS in File 02 must additionally verify request ownership.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.guard_hospital_request_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  caller_role TEXT;
BEGIN
  SELECT su.role
  INTO caller_role
  FROM public.sosync_users AS su
  WHERE su.user_id = auth.uid()
    AND su.approval_status = 'approved';

  -- Approved operational roles may proceed subject to RLS policies.
  IF caller_role IN ('admin', 'dispatcher', 'hospital', 'police', 'responder') THEN
    RETURN NEW;
  END IF;

  -- Citizens cannot change ownership, hospital, emergency, reference code,
  -- reviewer or notes while cancelling.
  IF NEW.requester_id IS DISTINCT FROM OLD.requester_id
     OR NEW.hospital_id IS DISTINCT FROM OLD.hospital_id
     OR NEW.emergency_id IS DISTINCT FROM OLD.emergency_id
     OR NEW.code IS DISTINCT FROM OLD.code
     OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
     OR NEW.notes IS DISTINCT FROM OLD.notes THEN
    RAISE EXCEPTION 'Citizens cannot modify protected hospital request fields.'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status NOT IN ('Pending', 'Requested')
     OR NEW.status <> 'Cancelled' THEN
    RAISE EXCEPTION
      'Citizens can only cancel Pending or Requested hospital bookings.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_hospital_request_update
  ON public.hospital_requests;

CREATE TRIGGER trg_guard_hospital_request_update
  BEFORE UPDATE ON public.hospital_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_hospital_request_update();

-- ============================================================================
-- SECURE EMERGENCY SUBMISSION FUNCTION
--
-- Guests can submit emergency reports without being granted SELECT access
-- to emergencies, status_history or notifications.
--
-- The function returns only a confirmation object.
-- Guest submissions cannot select a hospital.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.submit_sosync_emergency(
  p_reporter_name TEXT,
  p_reporter_phone TEXT,
  p_type TEXT,
  p_priority TEXT,
  p_description TEXT,
  p_address TEXT,
  p_sector TEXT,
  p_latitude DOUBLE PRECISION,
  p_longitude DOUBLE PRECISION,
  p_required_hospital_id UUID DEFAULT NULL,
  p_nearest_hospital_name TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id UUID;
  v_emergency_id UUID;
  v_code TEXT;
  v_reported_at TIMESTAMPTZ;
  v_safe_priority TEXT;
  v_type TEXT;
  v_required_hospital_id UUID;
  v_nearest_hospital_name TEXT;
BEGIN
  -- Validate reporter details.
  IF pg_catalog.char_length(pg_catalog.trim(COALESCE(p_reporter_name, ''))) < 2 THEN
    RAISE EXCEPTION 'Reporter name must contain at least 2 characters.';
  END IF;

  IF pg_catalog.char_length(pg_catalog.trim(COALESCE(p_reporter_phone, ''))) < 7 THEN
    RAISE EXCEPTION 'A valid reporter phone number is required.';
  END IF;

  IF pg_catalog.char_length(pg_catalog.trim(COALESCE(p_description, ''))) < 3 THEN
    RAISE EXCEPTION 'Incident description is required.';
  END IF;

  IF pg_catalog.char_length(pg_catalog.trim(COALESCE(p_sector, ''))) < 2 THEN
    RAISE EXCEPTION 'Sector is required.';
  END IF;

  IF p_latitude IS NULL OR p_longitude IS NULL
     OR p_latitude NOT BETWEEN -90 AND 90
     OR p_longitude NOT BETWEEN -180 AND 180 THEN
    RAISE EXCEPTION 'A valid emergency location is required.';
  END IF;

  v_safe_priority := COALESCE(
    NULLIF(pg_catalog.trim(p_priority), ''),
    'High'
  );

  IF v_safe_priority NOT IN ('Low', 'Medium', 'High', 'Critical') THEN
    v_safe_priority := 'High';
  END IF;

  v_type := COALESCE(
    NULLIF(pg_catalog.trim(p_type), ''),
    'Other Emergency'
  );

  -- Never accept a user ID supplied by the browser.
  v_user_id := auth.uid();

  -- Only authenticated users may submit a selected hospital.
  -- Guests cannot choose a hospital through this function.
  IF v_user_id IS NULL THEN
    v_required_hospital_id := NULL;
    v_nearest_hospital_name := NULL;
  ELSE
    v_required_hospital_id := p_required_hospital_id;
    v_nearest_hospital_name := NULLIF(
      pg_catalog.trim(COALESCE(p_nearest_hospital_name, '')),
      ''
    );
  END IF;

  v_code := 'EMG-' ||
    pg_catalog.upper(
      pg_catalog.substr(
        pg_catalog.replace(pg_catalog.gen_random_uuid()::TEXT, '-', ''),
        1,
        8
      )
    );

  INSERT INTO public.emergencies (
    code,
    user_id,
    required_hospital_id,
    reporter_name,
    reporter_phone,
    type,
    priority,
    description,
    address,
    sector,
    latitude,
    longitude,
    status,
    nearest_hospital_name,
    response_time
  )
  VALUES (
    v_code,
    v_user_id,
    v_required_hospital_id,
    pg_catalog.trim(p_reporter_name),
    pg_catalog.trim(p_reporter_phone),
    v_type,
    v_safe_priority,
    pg_catalog.trim(p_description),
    COALESCE(pg_catalog.trim(p_address), ''),
    pg_catalog.trim(p_sector),
    p_latitude,
    p_longitude,
    'Open',
    COALESCE(v_nearest_hospital_name, ''),
    'Pending'
  )
  RETURNING emergency_id, reported_at
  INTO v_emergency_id, v_reported_at;

  -- Create the initial lifecycle entry in the same transaction.
  INSERT INTO public.status_history (
    emergency_id,
    changed_by,
    step,
    status,
    note
  )
  VALUES (
    v_emergency_id,
    v_user_id,
    'Reported',
    'Open',
    pg_catalog.format(
      'Emergency reported in %s',
      pg_catalog.trim(p_sector)
    )
  );

  -- This notification is internal; it does not grant public read access.
  INSERT INTO public.notifications (
    user_id,
    emergency_id,
    target_role,
    message,
    type
  )
  VALUES (
    v_user_id,
    v_emergency_id,
    'dispatcher',
    pg_catalog.format(
      'Emergency %s (%s) reported in %s',
      v_code,
      v_type,
      pg_catalog.trim(p_sector)
    ),
    'error'
  );

  RETURN pg_catalog.jsonb_build_object(
    'emergency_id', v_emergency_id,
    'code', v_code,
    'status', 'Open',
    'reported_at', v_reported_at
  );
END;
$$;

-- Remove default PUBLIC execution and grant only the intended client roles.
REVOKE ALL ON FUNCTION public.submit_sosync_emergency(
  TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, UUID, TEXT
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.submit_sosync_emergency(
  TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, UUID, TEXT
) TO anon, authenticated;

-- ============================================================================
-- SOSYNC AUTH SIGNUP PROVISIONING
--
-- Public signup always creates a citizen profile.
-- Officer applications remain pending until approved by an administrator.
-- This uses a separate trigger and does not modify Fee Management triggers.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_sosync_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  display_name TEXT;
  user_phone TEXT;
  portal_type TEXT;
  req_badge TEXT;
  req_role TEXT;
  req_rank TEXT;
  req_agency_code TEXT;
  resolved_agency_id UUID;
BEGIN
  display_name := COALESCE(
    NULLIF(pg_catalog.trim(NEW.raw_user_meta_data ->> 'full_name'), ''),
    NULLIF(pg_catalog.trim(NEW.raw_user_meta_data ->> 'name'), ''),
    NULLIF(pg_catalog.split_part(COALESCE(NEW.email, ''), '@', 1), ''),
    'SOSync User'
  );

  IF pg_catalog.char_length(pg_catalog.trim(display_name)) < 2 THEN
    display_name := 'SOSync User';
  END IF;

  user_phone := NULLIF(
    pg_catalog.trim(NEW.raw_user_meta_data ->> 'phone'),
    ''
  );

  portal_type := COALESCE(
    NEW.raw_user_meta_data ->> 'portal',
    'citizen'
  );

  -- Unknown portal values are treated as citizen signup.
  IF portal_type NOT IN ('citizen', 'officer') THEN
    portal_type := 'citizen';
  END IF;

  -- Never accept a role from signup metadata.
  INSERT INTO public.sosync_users (
    user_id,
    name,
    phone,
    email,
    role,
    approval_status
  )
  VALUES (
    NEW.id,
    display_name,
    user_phone,
    NEW.email,
    'citizen',
    CASE
      WHEN portal_type = 'officer' THEN 'pending'
      ELSE 'approved'
    END
  )
  ON CONFLICT DO NOTHING;

  -- Create a pending officer application when using the officer portal.
  IF portal_type = 'officer' THEN

    req_badge := COALESCE(
      NULLIF(
        pg_catalog.trim(NEW.raw_user_meta_data ->> 'badge_id'),
        ''
      ),
      'APP-' ||
        pg_catalog.upper(
          pg_catalog.substr(
            pg_catalog.replace(NEW.id::TEXT, '-', ''),
            1,
            8
          )
        )
    );

    req_role := COALESCE(
      NEW.raw_user_meta_data ->> 'requested_role',
      'responder'
    );

    IF req_role NOT IN ('dispatcher', 'responder', 'police', 'hospital') THEN
      req_role := 'responder';
    END IF;

    req_rank := COALESCE(
      NULLIF(pg_catalog.trim(NEW.raw_user_meta_data ->> 'rank'), ''),
      'Applicant Officer'
    );

    req_agency_code := NULLIF(
      pg_catalog.trim(NEW.raw_user_meta_data ->> 'agency_code'),
      ''
    );

    resolved_agency_id := NULL;

    IF req_agency_code IS NOT NULL THEN
      SELECT a.agency_id
      INTO resolved_agency_id
      FROM public.agencies AS a
      WHERE a.code = req_agency_code
      LIMIT 1;
    END IF;

    INSERT INTO public.officers (
      user_id,
      name,
      badge_id,
      email,
      phone,
      rank,
      requested_role,
      agency_id,
      status,
      approval_status
    )
    VALUES (
      NEW.id,
      display_name,
      req_badge,
      NEW.email,
      user_phone,
      req_rank,
      req_role,
      resolved_agency_id,
      'Off Duty',
      'pending'
    )
    ON CONFLICT DO NOTHING;

  END IF;

  RETURN NEW;
END;
$$;

-- The trigger invokes this function; application users must not call it directly.
REVOKE ALL ON FUNCTION public.handle_new_sosync_user() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.handle_new_sosync_user() FROM anon;
REVOKE ALL ON FUNCTION public.handle_new_sosync_user() FROM authenticated;

DROP TRIGGER IF EXISTS on_sosync_auth_user_created ON auth.users;

CREATE TRIGGER on_sosync_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_sosync_user();

-- ============================================================================
-- END OF FILE 01_sosync_schema.sql
-- ============================================================================
