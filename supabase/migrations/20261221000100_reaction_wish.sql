-- =============================================================================
-- "Wünsch ich mir" als eigene Reaktion (getrennt vom Like).
-- Eigene Datei, weil ein neuer Enum-Wert erst nach dem Commit nutzbar ist.
-- =============================================================================
alter type public.reaction_type add value if not exists 'wish' after 'like';
