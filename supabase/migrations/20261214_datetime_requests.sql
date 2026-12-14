-- Cloud time request: the app sets command = 1, the device answers by
-- writing the current date and time into device_datetime_settings.
-- The firmware listens only for UPDATE on this table.

CREATE TABLE IF NOT EXISTS public.datetime_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  device_id UUID NOT NULL REFERENCES public.devices(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  command INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  completed_at TIMESTAMPTZ,
  error_message TEXT
);

CREATE INDEX IF NOT EXISTS datetime_requests_device_updated_idx
  ON public.datetime_requests (device_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS datetime_requests_user_id_idx
  ON public.datetime_requests (user_id);

ALTER TABLE public.datetime_requests ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.datetime_requests
  TO anon, authenticated, service_role;

DROP POLICY IF EXISTS "Users can view their own datetime requests"
  ON public.datetime_requests;
CREATE POLICY "Users can view their own datetime requests"
  ON public.datetime_requests
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can insert their own datetime requests"
  ON public.datetime_requests;
CREATE POLICY "Users can insert their own datetime requests"
  ON public.datetime_requests
  FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can update their own datetime requests"
  ON public.datetime_requests;
CREATE POLICY "Users can update their own datetime requests"
  ON public.datetime_requests
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can delete their own datetime requests"
  ON public.datetime_requests;
CREATE POLICY "Users can delete their own datetime requests"
  ON public.datetime_requests
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "datetime_requests_device_policy"
  ON public.datetime_requests;
CREATE POLICY "datetime_requests_device_policy"
  ON public.datetime_requests
  FOR ALL
  USING (
    device_id IN (
      SELECT d.id
      FROM public.devices d
      LEFT JOIN public.device_types dt ON d.device_type_id = dt.id
      LEFT JOIN public.rooms r ON dt.room_id = r.id
      LEFT JOIN public.floors f ON r.floor_id = f.id
      LEFT JOIN public.homes h ON f.home_id = h.id
      WHERE h.user_id = (SELECT auth.uid())
         OR d.user_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS "shared_device_access" ON public.datetime_requests;
CREATE POLICY "shared_device_access"
  ON public.datetime_requests
  FOR ALL
  TO authenticated
  USING (
    device_id IN (SELECT device_id FROM public.shared_device_paths())
  )
  WITH CHECK (
    device_id IN (SELECT device_id FROM public.shared_device_paths())
  );

DROP TRIGGER IF EXISTS aa_enforce_device_owner_user_id
  ON public.datetime_requests;
CREATE TRIGGER aa_enforce_device_owner_user_id
  BEFORE INSERT OR UPDATE ON public.datetime_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_device_owner_user_id();

DROP TRIGGER IF EXISTS update_datetime_requests_updated_at
  ON public.datetime_requests;
CREATE TRIGGER update_datetime_requests_updated_at
  BEFORE UPDATE ON public.datetime_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'datetime_requests'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.datetime_requests;
  END IF;
END $$;
