/*
===============================================================================
 Script:      08_monitoring_blocking.sql
 Task:        Blocking simulation, and the core monitoring DMVs
 DBA skill:   Recognizing and resolving blocking sessions -- one of the most
              common "prod is slow" pages a DBA gets.

 How to run the blocking drill (needs TWO query tabs in ADS):
   Tab 1: run Step A, then STOP -- do not run anything else, leave the
          transaction open.
   Tab 2: run Step B -- it will hang, blocked by Tab 1.
   Back in a THIRD tab: run Step C to find and identify the blocker.
   Tab 1: run Step D to release the lock -- Tab 2 will then complete.
===============================================================================
*/

USE MusicStreamDB;
GO

-- ============================================================================
-- STEP A (run in Tab 1, then stop -- leave this transaction open)
-- ============================================================================

BEGIN TRANSACTION;
UPDATE music.Users SET Country = 'Bangladesh' WHERE UserID = 1;
-- Deliberately NOT committing yet -- this holds a lock on UserID = 1

-- ============================================================================
-- STEP B (run in Tab 2 -- this will hang, waiting on Tab 1's lock)
-- ============================================================================

-- UPDATE music.Users SET Country = 'Canada' WHERE UserID = 1;

-- ============================================================================
-- STEP C (run in Tab 3 -- find out what's blocking what)
-- ============================================================================

SELECT
    blocking.session_id       AS BlockingSessionID,
    blocked.session_id        AS BlockedSessionID,
    blocked.wait_type,
    blocked.wait_time         AS WaitTimeMs,
    blocked_text.text         AS BlockedQueryText
FROM sys.dm_exec_requests blocked
JOIN sys.dm_exec_sessions blocking
    ON blocked.blocking_session_id = blocking.session_id
CROSS APPLY sys.dm_exec_sql_text(blocked.sql_handle) blocked_text
WHERE blocked.blocking_session_id <> 0;
GO

-- To actually kill a blocker in a real emergency (use with real caution --
-- this rolls back whatever that session was doing):
--   KILL <BlockingSessionID>;

-- ============================================================================
-- STEP D (back in Tab 1 -- release the lock so Tab 2 can complete)
-- ============================================================================

-- COMMIT TRANSACTION;
-- or: ROLLBACK TRANSACTION;

-- ============================================================================
-- General-purpose monitoring queries worth keeping bookmarked
-- ============================================================================

-- Currently running requests, longest first
SELECT
    r.session_id, r.status, r.command, r.wait_type, r.wait_time,
    r.cpu_time, r.total_elapsed_time, t.text AS QueryText
FROM sys.dm_exec_requests r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.session_id > 50 -- exclude system sessions
ORDER BY r.total_elapsed_time DESC;
GO

-- Top wait types instance-wide (what is SQL Server spending time waiting on?)
SELECT TOP 10
    wait_type, wait_time_ms, waiting_tasks_count,
    wait_time_ms / NULLIF(waiting_tasks_count, 0) AS avg_wait_ms
FROM sys.dm_os_wait_stats
WHERE wait_type NOT LIKE '%SLEEP%' AND wait_time_ms > 0
ORDER BY wait_time_ms DESC;
GO

-- Missing index suggestions -- SQL Server tracks these automatically
SELECT
    mid.statement                              AS TableName,
    mig.avg_user_impact,
    mid.equality_columns,
    mid.inequality_columns,
    mid.included_columns
FROM sys.dm_db_missing_index_details mid
JOIN sys.dm_db_missing_index_groups mig_g ON mid.index_handle = mig_g.index_handle
JOIN sys.dm_db_missing_index_group_stats mig ON mig_g.index_group_handle = mig.group_handle
ORDER BY mig.avg_user_impact DESC;
GO

-- Index usage stats -- are your indexes actually being used, or dead weight?
SELECT
    OBJECT_NAME(s.object_id) AS TableName,
    i.name AS IndexName,
    s.user_seeks, s.user_scans, s.user_lookups, s.user_updates
FROM sys.dm_db_index_usage_stats s
JOIN sys.indexes i ON s.object_id = i.object_id AND s.index_id = i.index_id
WHERE OBJECTPROPERTY(s.object_id, 'IsUserTable') = 1
ORDER BY s.user_seeks + s.user_scans DESC;
GO
