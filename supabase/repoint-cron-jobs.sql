-- Point every scheduled job at a new app address after moving hosts.
--
-- The jobs created by the numbered migrations call the app by its full URL, so
-- they keep calling the old host until this runs. Set new_url (and old_url, if
-- yours differs), then run the whole file in the Supabase SQL editor. It only
-- swaps the address: schedules, the bearer token and each job's conditions stay
-- as they are. Running it twice is harmless: the second run finds nothing to change.
-- If the list at the end still shows the old address, old_url did not match it.

DO $$
DECLARE
  old_url text := 'https://hl-webhook-trader.vercel.app';
  new_url text := 'https://YOUR-APP.up.railway.app';  -- e.g. https://tideframe-production.up.railway.app
  job record;
  moved int := 0;
BEGIN
  old_url := regexp_replace(old_url, '/+$', '');
  new_url := regexp_replace(new_url, '/+$', '');
  IF new_url LIKE '%YOUR-APP%' OR new_url !~ '^https://[^/]+$' THEN
    RAISE EXCEPTION 'Set new_url to the app address first, e.g. https://my-app.up.railway.app';
  END IF;

  FOR job IN
    SELECT jobid, command FROM cron.job WHERE position(old_url || '/api/' IN command) > 0
  LOOP
    PERFORM cron.alter_job(job.jobid, command := replace(job.command, old_url || '/api/', new_url || '/api/'));
    moved := moved + 1;
  END LOOP;

  RAISE NOTICE 'Repointed % scheduled jobs from % to %', moved, old_url, new_url;
END $$;

-- What each job calls now. Run this part on its own to check before or after.
SELECT jobname, schedule, active, substring(command FROM 'https?://[^'']+') AS calls
FROM cron.job
ORDER BY jobname;
