-- Device MAC-Adresse des ESP32-H2.
-- Angewendet als Migration "rename_espnow_mac_to_device_mac" (Projekt vaornyvqpipgzrgbfyre).
-- Bestehende Werte bleiben erhalten. RLS bleibt unveraendert.

ALTER TABLE public.devices RENAME COLUMN espnow_mac TO device_mac;
ALTER TABLE public.matter_settings RENAME COLUMN espnow_mac TO device_mac;

COMMENT ON COLUMN public.devices.device_mac IS
  'Device MAC-Adresse des ESP32-H2 aus live_state_response';
COMMENT ON COLUMN public.matter_settings.device_mac IS
  'Device MAC-Adresse des ESP32-H2 aus live_state_response';
