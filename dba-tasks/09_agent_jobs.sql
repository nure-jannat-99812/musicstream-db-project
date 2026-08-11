/*
===============================================================================
 Script:      09_agent_jobs.sql
 Task:        Automated maintenance via SQL Server Agent
 DBA skill:   Scheduling recurring maintenance instead of doing it manually --
              this is what actually runs in production, every night, without
              anyone remembering to click a button.

 Note: SQL Server Agent must be running in your container. The standard
 Linux container image includes it, but it's off by default in some setups.
 Check first:
     SELECT dss.status_desc
     FROM sys.dm_server_services dss
     WHERE dss.servicename LIKE 'SQL Server Agent%';
===============================================================================
*/

USE msdb;
GO

-- ============================================================================
-- 1. Create the job
-- ============================================================================

EXEC dbo.sp_add_job
    @job_name = N'MusicStreamDB - Nightly Maintenance';
GO

-- ============================================================================
-- 2. Add a step: integrity check + conditional index maintenance
-- ============================================================================

EXEC sp_add_jobstep
    @job_name = N'MusicStreamDB - Nightly Maintenance',
    @step_name = N'Integrity Check',
    @subsystem = N'TSQL',
    @command = N'DBCC CHECKDB (''MusicStreamDB'') WITH NO_INFOMSGS;',
    @database_name = N'master',
    @on_success_action = 3, -- go to next step
    @on_fail_action = 2;    -- quit job reporting failure
GO

EXEC sp_add_jobstep
    @job_name = N'MusicStreamDB - Nightly Maintenance',
    @step_name = N'Rebuild Fragmented Indexes',
    @subsystem = N'TSQL',
    @command = N'
        DECLARE @sql NVARCHAR(MAX) = N'''';
        SELECT @sql += N''ALTER INDEX '' + QUOTENAME(i.name) + N'' ON '' +
            QUOTENAME(OBJECT_SCHEMA_NAME(ips.object_id)) + N''.'' +
            QUOTENAME(OBJECT_NAME(ips.object_id)) +
            CASE WHEN ips.avg_fragmentation_in_percent > 30
                 THEN N'' REBUILD;'' ELSE N'' REORGANIZE;'' END + CHAR(10)
        FROM sys.dm_db_index_physical_stats(DB_ID(''MusicStreamDB''), NULL, NULL, NULL, ''LIMITED'') ips
        JOIN sys.indexes i ON ips.object_id = i.object_id AND ips.index_id = i.index_id
        WHERE ips.avg_fragmentation_in_percent > 5 AND ips.page_count > 100;
        EXEC sp_executesql @sql;
    ',
    @database_name = N'MusicStreamDB';
GO

-- ============================================================================
-- 3. Schedule it -- every night at 2:00 AM
-- ============================================================================

EXEC dbo.sp_add_jobschedule
    @job_name = N'MusicStreamDB - Nightly Maintenance',
    @name = N'Nightly 2AM',
    @freq_type = 4,        -- daily
    @freq_interval = 1,
    @active_start_time = 020000;
GO

-- ============================================================================
-- 4. Attach the job to this server so it actually runs
-- ============================================================================

EXEC dbo.sp_add_jobserver
    @job_name = N'MusicStreamDB - Nightly Maintenance';
GO

-- ============================================================================
-- 5. Test it immediately (don't wait until 2 AM to find out it's broken)
-- ============================================================================

EXEC dbo.sp_start_job @job_name = N'MusicStreamDB - Nightly Maintenance';
GO

-- Check the outcome
EXEC dbo.sp_help_jobhistory @job_name = N'MusicStreamDB - Nightly Maintenance';
GO

-- ============================================================================
-- Cleanup (run only if you want to remove this practice job)
-- ============================================================================

-- EXEC dbo.sp_delete_job @job_name = N'MusicStreamDB - Nightly Maintenance';
