-- Midnight Store: minimum Data API privileges for existing workspace tables.
-- Row-level security policies remain enabled and continue to isolate each user's rows.
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM anon;
REVOKE TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON ALL TABLES IN SCHEMA public FROM authenticated;

GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.workspace_projects TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.business_registrations TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.client_records TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.calendar_events TO authenticated;
GRANT SELECT, INSERT ON TABLE public.payment_orders TO authenticated;
GRANT SELECT, INSERT ON TABLE public.workspace_activity TO authenticated;

-- This function is invoked by the auth.users trigger, not directly by browser users.
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated, service_role;
