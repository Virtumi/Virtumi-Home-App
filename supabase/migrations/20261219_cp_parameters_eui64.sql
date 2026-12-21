-- Thread-Zieladresse fuer public.cp_parameters.
-- MAC bleibt erhalten. eui64 ist die 16-stellige Thread-EUI-64 ohne Doppelpunkte.
-- RLS bleibt unveraendert (Policies laufen ueber device_id).

ALTER TABLE public.cp_parameters
  ADD COLUMN IF NOT EXISTS eui64 text NOT NULL DEFAULT '';

COMMENT ON COLUMN public.cp_parameters.eui64 IS
  'Thread EUI-64 des Zielgeraets, 16 Hex-Zeichen ohne Doppelpunkte';

UPDATE public.cp_parameters
SET eui64 = lower(eui64)
WHERE eui64 <> lower(eui64);

-- Backfill ueber matter_settings.espnow_mac
UPDATE public.cp_parameters p
SET eui64 = lower(regexp_replace(m.thread_eui64, '[^0-9A-Fa-f]', '', 'g'))
FROM public.matter_settings m
WHERE coalesce(p.eui64, '') = ''
  AND m.thread_eui64 IS NOT NULL
  AND length(regexp_replace(m.thread_eui64, '[^0-9A-Fa-f]', '', 'g')) = 16
  AND lower(replace(coalesce(p.mac_address, ''), ':', ''))
    = lower(replace(coalesce(m.espnow_mac, ''), ':', ''));

-- Backfill ueber devices.espnow_mac oder devices.mac_address
UPDATE public.cp_parameters p
SET eui64 = lower(regexp_replace(m.thread_eui64, '[^0-9A-Fa-f]', '', 'g'))
FROM public.devices d
JOIN public.matter_settings m ON m.device_id = d.id
WHERE coalesce(p.eui64, '') = ''
  AND m.thread_eui64 IS NOT NULL
  AND length(regexp_replace(m.thread_eui64, '[^0-9A-Fa-f]', '', 'g')) = 16
  AND (
    lower(replace(coalesce(p.mac_address, ''), ':', ''))
      = lower(replace(coalesce(d.espnow_mac, ''), ':', ''))
    OR lower(replace(coalesce(p.mac_address, ''), ':', ''))
      = lower(replace(coalesce(d.mac_address, ''), ':', ''))
  );

ALTER TABLE public.cp_parameters
  DROP CONSTRAINT IF EXISTS cp_parameters_eui64_check;

ALTER TABLE public.cp_parameters
  ADD CONSTRAINT cp_parameters_eui64_check
  CHECK (eui64 = '' OR eui64 ~ '^[0-9a-f]{16}$');
