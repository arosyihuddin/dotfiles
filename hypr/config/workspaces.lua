-- Keep one initial workspace persistent on each configured monitor.
-- Numeric workspace IDs are allocated dynamically in per-monitor ranges.
-- Each monitor gets a block of one million IDs; this avoids practical workspace limits.
hl.workspace_rule({ workspace = "name:gaming", monitor = PRIMARY_MONITOR, default = true })
hl.workspace_rule({ workspace = "1", monitor = MONITOR1, default = true, persistent = true })
hl.workspace_rule({ workspace = "1000001", monitor = MONITOR2, default = true, persistent = true })

-- For other layouts such as scrolling, see example below
-- hl.workspace_rule({ workspace = "1", monitor = MONITOR1, default = true, persistent = true, layout = "scrolling" })
