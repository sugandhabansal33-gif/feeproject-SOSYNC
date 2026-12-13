
-- ============================================================================
-- 02_sosync_rls_policies.sql
-- Hardened Row Level Security, Security Helpers, Approval RPC & Realtime
-- Completely separate from Fee Management RLS policies.
-- Run SECOND, after 01_sosync_schema.sql.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Enable RLS on all SOSync tables
-- ----------------------------------------------------------------------------

ALTER TABLE public.sosync_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.agencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.officers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_facilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hospital_availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ambulances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hospital_requests ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 1. Non-recursive security-definer helper functions
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.sosync_current_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT u.role
    FROM public.sosync_users AS u
    WHERE u.user_id = auth.uid()
      AND u.approval_status = 'approved'
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.is_sosync_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT COALESCE(
        public.sosync_current_role() = 'admin',
        FALSE
    );
$$;

CREATE OR REPLACE FUNCTION public.is_sosync_officer()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT COALESCE(
        public.sosync_current_role() IN (
            'admin',
            'dispatcher',
            'responder',
            'police',
            'hospital'
        ),
        FALSE
    );
$$;

CREATE OR REPLACE FUNCTION public.is_sosync_dispatch_staff()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT COALESCE(
        public.sosync_current_role() IN ('admin', 'dispatcher'),
        FALSE
    );
$$;

CREATE OR REPLACE FUNCTION public.owns_sosync_emergency(
    target_emergency_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.emergencies AS e
        WHERE e.emergency_id = target_emergency_id
          AND e.user_id = auth.uid()
    );
$$;

CREATE OR REPLACE FUNCTION public.is_assigned_hospital_staff(
    target_hospital_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT (
        public.sosync_current_role() = 'hospital'
        AND (
            EXISTS (
                SELECT 1
                FROM public.medical_facilities AS mf
                WHERE mf.hospital_id = target_hospital_id
                  AND mf.manager_user_id = auth.uid()
            )
            OR EXISTS (
                SELECT 1
                FROM public.officers AS o
                WHERE o.user_id = auth.uid()
                  AND o.approval_status = 'approved'
                  AND o.hospital_id = target_hospital_id
            )
        )
    );
$$;

-- Prevent users from changing their own role or approval status.
CREATE OR REPLACE FUNCTION public.sosync_user_protected_fields_unchanged(
    new_role TEXT,
    new_approval_status TEXT
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.sosync_users AS u
        WHERE u.user_id = auth.uid()
          AND u.role = new_role
          AND u.approval_status = new_approval_status
    );
$$;

-- Prevent officers from changing their own protected application fields.
CREATE OR REPLACE FUNCTION public.sosync_officer_protected_fields_unchanged(
    new_approval_status TEXT,
    new_requested_role TEXT,
    new_hospital_id UUID,
    new_agency_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.officers AS o
        WHERE o.user_id = auth.uid()
          AND o.approval_status = new_approval_status
          AND o.requested_role = new_requested_role
          AND o.hospital_id IS NOT DISTINCT FROM new_hospital_id
          AND o.agency_id IS NOT DISTINCT FROM new_agency_id
    );
$$;

-- Restrict helper execution to authenticated users.
REVOKE ALL ON FUNCTION public.sosync_current_role() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_sosync_admin() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_sosync_officer() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_sosync_dispatch_staff() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.owns_sosync_emergency(UUID) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_assigned_hospital_staff(UUID) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.sosync_user_protected_fields_unchanged(TEXT, TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.sosync_officer_protected_fields_unchanged(TEXT, TEXT, UUID, UUID) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.sosync_current_role() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_sosync_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_sosync_officer() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_sosync_dispatch_staff() TO authenticated;
GRANT EXECUTE ON FUNCTION public.owns_sosync_emergency(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_assigned_hospital_staff(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.sosync_user_protected_fields_unchanged(TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.sosync_officer_protected_fields_unchanged(TEXT, TEXT, UUID, UUID) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. Admin RPC: Approve or reject officer applications
-- Admin cannot approve themselves or grant another user admin privileges.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.approve_sosync_officer(
    target_officer_id UUID,
    decision TEXT,
    assigned_role TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    target_rec RECORD;
    final_role TEXT;
BEGIN
    IF NOT public.is_sosync_admin() THEN
        RAISE EXCEPTION
            'Only an approved SOSync administrator can review officer applications.'
            USING ERRCODE = '42501';
    END IF;

    IF decision NOT IN ('approved', 'rejected') THEN
        RAISE EXCEPTION 'Decision must be approved or rejected.';
    END IF;

    SELECT *
    INTO target_rec
    FROM public.officers
    WHERE officer_id = target_officer_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Officer application not found.';
    END IF;

    IF target_rec.user_id = auth.uid() THEN
        RAISE EXCEPTION
            'Administrators cannot review their own officer application.'
            USING ERRCODE = '42501';
    END IF;

    IF decision = 'approved' THEN

        final_role := COALESCE(
            NULLIF(pg_catalog.trim(assigned_role), ''),
            target_rec.requested_role
        );

        IF final_role NOT IN (
            'dispatcher',
            'responder',
            'police',
            'hospital'
        ) THEN
            RAISE EXCEPTION
                'Invalid officer role. Admin privileges cannot be granted through officer approval.'
                USING ERRCODE = '42501';
        END IF;

        UPDATE public.officers
        SET approval_status = 'approved',
            requested_role = final_role,
            status = 'Available',
            reviewed_by = auth.uid(),
            reviewed_at = pg_catalog.now()
        WHERE officer_id = target_officer_id;

        IF target_rec.user_id IS NOT NULL THEN
            UPDATE public.sosync_users
            SET role = final_role,
                approval_status = 'approved'
            WHERE user_id = target_rec.user_id;
        END IF;

    ELSE

        UPDATE public.officers
        SET approval_status = 'rejected',
            status = 'Off Duty',
            reviewed_by = auth.uid(),
            reviewed_at = pg_catalog.now()
        WHERE officer_id = target_officer_id;

        IF target_rec.user_id IS NOT NULL THEN
            UPDATE public.sosync_users
            SET role = 'citizen',
                approval_status = 'rejected'
            WHERE user_id = target_rec.user_id;
        END IF;

        final_role := 'citizen';

    END IF;

    RETURN pg_catalog.jsonb_build_object(
        'officer_id', target_officer_id,
        'decision', decision,
        'assigned_role', final_role
    );
END;
$$;

REVOKE ALL ON FUNCTION public.approve_sosync_officer(UUID, TEXT, TEXT)
FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.approve_sosync_officer(UUID, TEXT, TEXT)
TO authenticated;

-- Guests and authenticated citizens submit emergencies through the
-- SECURITY DEFINER RPC from File 1, not through direct table insertion.
REVOKE ALL ON FUNCTION public.submit_sosync_emergency(
    TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT,
    DOUBLE PRECISION, DOUBLE PRECISION, UUID, TEXT
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.submit_sosync_emergency(
    TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT,
    DOUBLE PRECISION, DOUBLE PRECISION, UUID, TEXT
) TO anon, authenticated;

-- ----------------------------------------------------------------------------
-- 3. sosync_users policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "sosync_users_select" ON public.sosync_users;

CREATE POLICY "sosync_users_select"
ON public.sosync_users
FOR SELECT
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_dispatch_staff()
);

DROP POLICY IF EXISTS "sosync_users_insert_own_citizen" ON public.sosync_users;

CREATE POLICY "sosync_users_insert_own_citizen"
ON public.sosync_users
FOR INSERT
TO authenticated
WITH CHECK (
    user_id = auth.uid()
    AND role = 'citizen'
    AND approval_status = 'approved'
);

DROP POLICY IF EXISTS "sosync_users_update_own_or_admin" ON public.sosync_users;

CREATE POLICY "sosync_users_update_own_or_admin"
ON public.sosync_users
FOR UPDATE
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_admin()
)
WITH CHECK (
    public.is_sosync_admin()
    OR (
        user_id = auth.uid()
        AND public.sosync_user_protected_fields_unchanged(
            role,
            approval_status
        )
    )
);

DROP POLICY IF EXISTS "sosync_users_delete_admin" ON public.sosync_users;

CREATE POLICY "sosync_users_delete_admin"
ON public.sosync_users
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 4. locations policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "locations_select_public" ON public.locations;
DROP POLICY IF EXISTS "locations_select_authenticated" ON public.locations;

CREATE POLICY "locations_select_authenticated"
ON public.locations
FOR SELECT
TO authenticated
USING (TRUE);

DROP POLICY IF EXISTS "locations_write_officer" ON public.locations;

CREATE POLICY "locations_write_officer"
ON public.locations
FOR ALL
TO authenticated
USING (public.is_sosync_officer())
WITH CHECK (public.is_sosync_officer());

-- ----------------------------------------------------------------------------
-- 5. agencies policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "agencies_select_public" ON public.agencies;
DROP POLICY IF EXISTS "agencies_select_authenticated" ON public.agencies;

CREATE POLICY "agencies_select_authenticated"
ON public.agencies
FOR SELECT
TO authenticated
USING (public.is_sosync_officer());

DROP POLICY IF EXISTS "agencies_insert_admin" ON public.agencies;

CREATE POLICY "agencies_insert_admin"
ON public.agencies
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_admin());

DROP POLICY IF EXISTS "agencies_update_officer" ON public.agencies;

CREATE POLICY "agencies_update_officer"
ON public.agencies
FOR UPDATE
TO authenticated
USING (
    public.is_sosync_dispatch_staff()
    OR public.sosync_current_role() = 'police'
)
WITH CHECK (
    public.is_sosync_dispatch_staff()
    OR public.sosync_current_role() = 'police'
);

DROP POLICY IF EXISTS "agencies_delete_admin" ON public.agencies;

CREATE POLICY "agencies_delete_admin"
ON public.agencies
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 6. officers policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "officers_select_own_or_officer" ON public.officers;

CREATE POLICY "officers_select_own_or_officer"
ON public.officers
FOR SELECT
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_dispatch_staff()
);

DROP POLICY IF EXISTS "officers_insert_admin" ON public.officers;

CREATE POLICY "officers_insert_admin"
ON public.officers
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_admin());

DROP POLICY IF EXISTS "officers_update_own_or_admin" ON public.officers;

CREATE POLICY "officers_update_own_or_admin"
ON public.officers
FOR UPDATE
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_admin()
)
WITH CHECK (
    public.is_sosync_admin()
    OR (
        user_id = auth.uid()
        AND public.sosync_officer_protected_fields_unchanged(
            approval_status,
            requested_role,
            hospital_id,
            agency_id
        )
    )
);

DROP POLICY IF EXISTS "officers_delete_admin" ON public.officers;

CREATE POLICY "officers_delete_admin"
ON public.officers
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 7. medical_facilities policies
-- Authenticated users can view hospitals.
-- Only admin/dispatch staff can modify facility records.
-- Hospital staff update their assigned availability records instead.
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "medical_facilities_select_public" ON public.medical_facilities;
DROP POLICY IF EXISTS "medical_facilities_select_authenticated" ON public.medical_facilities;

CREATE POLICY "medical_facilities_select_authenticated"
ON public.medical_facilities
FOR SELECT
TO authenticated
USING (TRUE);

DROP POLICY IF EXISTS "medical_facilities_insert_admin" ON public.medical_facilities;

CREATE POLICY "medical_facilities_insert_admin"
ON public.medical_facilities
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_admin());

DROP POLICY IF EXISTS "medical_facilities_update_hospital_or_dispatch" ON public.medical_facilities;

CREATE POLICY "medical_facilities_update_dispatch"
ON public.medical_facilities
FOR UPDATE
TO authenticated
USING (public.is_sosync_dispatch_staff())
WITH CHECK (public.is_sosync_dispatch_staff());

DROP POLICY IF EXISTS "medical_facilities_delete_admin" ON public.medical_facilities;

CREATE POLICY "medical_facilities_delete_admin"
ON public.medical_facilities
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 8. hospital_availability policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "hospital_availability_select_public" ON public.hospital_availability;
DROP POLICY IF EXISTS "hospital_availability_select_authenticated" ON public.hospital_availability;

CREATE POLICY "hospital_availability_select_authenticated"
ON public.hospital_availability
FOR SELECT
TO authenticated
USING (TRUE);

DROP POLICY IF EXISTS "hospital_availability_write_hospital_or_dispatch" ON public.hospital_availability;
DROP POLICY IF EXISTS "hospital_availability_insert_assigned" ON public.hospital_availability;

CREATE POLICY "hospital_availability_insert_assigned"
ON public.hospital_availability
FOR INSERT
TO authenticated
WITH CHECK (
    public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
);

DROP POLICY IF EXISTS "hospital_availability_update_assigned" ON public.hospital_availability;

CREATE POLICY "hospital_availability_update_assigned"
ON public.hospital_availability
FOR UPDATE
TO authenticated
USING (
    public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
)
WITH CHECK (
    public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
);

DROP POLICY IF EXISTS "hospital_availability_delete_admin" ON public.hospital_availability;

CREATE POLICY "hospital_availability_delete_admin"
ON public.hospital_availability
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 9. ambulances policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "ambulances_select_public" ON public.ambulances;
DROP POLICY IF EXISTS "ambulances_select_officer" ON public.ambulances;

CREATE POLICY "ambulances_select_officer"
ON public.ambulances
FOR SELECT
TO authenticated
USING (public.is_sosync_officer());

DROP POLICY IF EXISTS "ambulances_insert_admin" ON public.ambulances;

CREATE POLICY "ambulances_insert_admin"
ON public.ambulances
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_admin());

DROP POLICY IF EXISTS "ambulances_update_responder_or_dispatch" ON public.ambulances;

CREATE POLICY "ambulances_update_responder_or_dispatch"
ON public.ambulances
FOR UPDATE
TO authenticated
USING (
    public.is_sosync_dispatch_staff()
    OR public.sosync_current_role() = 'responder'
)
WITH CHECK (
    public.is_sosync_dispatch_staff()
    OR public.sosync_current_role() = 'responder'
);

DROP POLICY IF EXISTS "ambulances_delete_admin" ON public.ambulances;

CREATE POLICY "ambulances_delete_admin"
ON public.ambulances
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 10. emergencies policies
-- Guests submit through submit_sosync_emergency().
-- Authenticated citizens can read only their own emergencies.
-- Approved officers can read and update emergency records.
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "emergencies_select_public" ON public.emergencies;
DROP POLICY IF EXISTS "emergencies_select_own_or_officer" ON public.emergencies;

CREATE POLICY "emergencies_select_own_or_officer"
ON public.emergencies
FOR SELECT
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_officer()
);

-- No direct citizen INSERT policy.
-- The SECURITY DEFINER RPC in File 1 handles citizen and guest submissions.
DROP POLICY IF EXISTS "emergencies_insert_reporter" ON public.emergencies;
DROP POLICY IF EXISTS "emergencies_insert_authenticated_own" ON public.emergencies;

CREATE POLICY "emergencies_insert_dispatch"
ON public.emergencies
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_dispatch_staff());

DROP POLICY IF EXISTS "emergencies_update_officer" ON public.emergencies;

CREATE POLICY "emergencies_update_officer"
ON public.emergencies
FOR UPDATE
TO authenticated
USING (public.is_sosync_officer())
WITH CHECK (public.is_sosync_officer());

DROP POLICY IF EXISTS "emergencies_delete_admin" ON public.emergencies;

CREATE POLICY "emergencies_delete_admin"
ON public.emergencies
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 11. responses policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "responses_select_public" ON public.responses;
DROP POLICY IF EXISTS "responses_select_own_or_officer" ON public.responses;

CREATE POLICY "responses_select_own_or_officer"
ON public.responses
FOR SELECT
TO authenticated
USING (
    public.is_sosync_officer()
    OR public.owns_sosync_emergency(emergency_id)
);

DROP POLICY IF EXISTS "responses_write_officer" ON public.responses;

CREATE POLICY "responses_write_officer"
ON public.responses
FOR ALL
TO authenticated
USING (public.is_sosync_officer())
WITH CHECK (public.is_sosync_officer());

-- ----------------------------------------------------------------------------
-- 12. routes policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "routes_select_public" ON public.routes;
DROP POLICY IF EXISTS "routes_select_own_or_officer" ON public.routes;

CREATE POLICY "routes_select_own_or_officer"
ON public.routes
FOR SELECT
TO authenticated
USING (
    public.is_sosync_officer()
    OR public.owns_sosync_emergency(emergency_id)
);

DROP POLICY IF EXISTS "routes_insert_public_or_officer" ON public.routes;
DROP POLICY IF EXISTS "routes_insert_officer" ON public.routes;

CREATE POLICY "routes_insert_officer"
ON public.routes
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_officer());

DROP POLICY IF EXISTS "routes_update_delete_officer" ON public.routes;

CREATE POLICY "routes_update_officer"
ON public.routes
FOR UPDATE
TO authenticated
USING (public.is_sosync_officer())
WITH CHECK (public.is_sosync_officer());

DROP POLICY IF EXISTS "routes_delete_admin" ON public.routes;

CREATE POLICY "routes_delete_admin"
ON public.routes
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 13. notifications policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "notifications_select_permitted" ON public.notifications;

CREATE POLICY "notifications_select_permitted"
ON public.notifications
FOR SELECT
TO authenticated
USING (
    user_id = auth.uid()
    OR public.is_sosync_officer()
);

DROP POLICY IF EXISTS "notifications_insert_permitted" ON public.notifications;
DROP POLICY IF EXISTS "notifications_insert_officer" ON public.notifications;

CREATE POLICY "notifications_insert_officer"
ON public.notifications
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_officer());

DROP POLICY IF EXISTS "notifications_update_own_or_officer" ON public.notifications;

CREATE POLICY "notifications_update_own_or_officer"
ON public.notifications
FOR UPDATE
TO authenticated
USING (
    public.is_sosync_officer()
    OR user_id = auth.uid()
)
WITH CHECK (
    public.is_sosync_officer()
    OR user_id = auth.uid()
);

DROP POLICY IF EXISTS "notifications_delete_admin" ON public.notifications;

CREATE POLICY "notifications_delete_admin"
ON public.notifications
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 14. status_history policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "status_history_select_public" ON public.status_history;
DROP POLICY IF EXISTS "status_history_select_own_or_officer" ON public.status_history;

CREATE POLICY "status_history_select_own_or_officer"
ON public.status_history
FOR SELECT
TO authenticated
USING (
    public.is_sosync_officer()
    OR public.owns_sosync_emergency(emergency_id)
);

DROP POLICY IF EXISTS "status_history_insert_reporter_or_officer" ON public.status_history;
DROP POLICY IF EXISTS "status_history_insert_officer" ON public.status_history;

CREATE POLICY "status_history_insert_officer"
ON public.status_history
FOR INSERT
TO authenticated
WITH CHECK (public.is_sosync_officer());

DROP POLICY IF EXISTS "status_history_delete_admin" ON public.status_history;

CREATE POLICY "status_history_delete_admin"
ON public.status_history
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 15. hospital_requests policies
-- ----------------------------------------------------------------------------

DROP POLICY IF EXISTS "hospital_requests_select_own_or_officer" ON public.hospital_requests;

CREATE POLICY "hospital_requests_select_own_or_officer"
ON public.hospital_requests
FOR SELECT
TO authenticated
USING (
    requester_id = auth.uid()
    OR public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
);

DROP POLICY IF EXISTS "hospital_requests_insert_own" ON public.hospital_requests;

CREATE POLICY "hospital_requests_insert_own"
ON public.hospital_requests
FOR INSERT
TO authenticated
WITH CHECK (
    requester_id = auth.uid()
    AND status = 'Pending'
    AND reviewed_by IS NULL
);

DROP POLICY IF EXISTS "hospital_requests_update_own_cancel_or_officer" ON public.hospital_requests;

CREATE POLICY "hospital_requests_update_own_cancel_or_officer"
ON public.hospital_requests
FOR UPDATE
TO authenticated
USING (
    requester_id = auth.uid()
    OR public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
)
WITH CHECK (
    public.is_sosync_dispatch_staff()
    OR public.is_assigned_hospital_staff(hospital_id)
    OR (
        requester_id = auth.uid()
        AND status = 'Cancelled'
    )
);

DROP POLICY IF EXISTS "hospital_requests_delete_admin" ON public.hospital_requests;

CREATE POLICY "hospital_requests_delete_admin"
ON public.hospital_requests
FOR DELETE
TO authenticated
USING (public.is_sosync_admin());

-- ----------------------------------------------------------------------------
-- 16. Supabase Realtime publication
-- ----------------------------------------------------------------------------

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'emergencies',
        'hospital_availability',
        'ambulances',
        'notifications',
        'hospital_requests'
    ]
    LOOP
        IF NOT EXISTS (
            SELECT 1
            FROM pg_catalog.pg_publication_tables
            WHERE pubname = 'supabase_realtime'
              AND schemaname = 'public'
              AND tablename = tbl
        ) THEN
            EXECUTE pg_catalog.format(
                'ALTER PUBLICATION supabase_realtime ADD TABLE public.%I',
                tbl
            );
        END IF;
    END LOOP;
END;
$$;

-- ============================================================================
-- END OF FILE 02
-- ============================================================================
