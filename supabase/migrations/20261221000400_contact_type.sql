-- =============================================================================
-- Profile für Menschen ohne App (z. B. Mama). Eigene Datei, weil ein neuer
-- Enum-Wert erst nach dem Commit nutzbar ist.
-- =============================================================================
alter type public.profile_type add value if not exists 'contact';
