-- Mode 3 = ESP-NOW fuer public.cp_parameters.
-- Firmware (COM_MODE_ESPNOW) und App (CpParameterMode.espNow) schreiben 1, 2 oder 3.
-- Die alte Constraint device_parameters_mode_check erlaubte nur 1 und 2 und lieferte HTTP 400.

ALTER TABLE public.cp_parameters
  DROP CONSTRAINT IF EXISTS device_parameters_mode_check;

ALTER TABLE public.cp_parameters
  DROP CONSTRAINT IF EXISTS cp_parameters_mode_check;

ALTER TABLE public.cp_parameters
  ADD CONSTRAINT cp_parameters_mode_check
  CHECK (mode = ANY (ARRAY[1, 2, 3]));

COMMENT ON CONSTRAINT cp_parameters_mode_check ON public.cp_parameters IS
  '1=Thread, 2=UDP, 3=ESP-NOW';
