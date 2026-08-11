/*
===============================================================================
 Script:      07_maintenance_indexing.sql
 Task:        Index fragmentation check, and rebuild vs reorganize decision
 DBA skill:   Recognizing when an index needs maintenance, and choosing the
              right operation (cheap reorganize vs heavier rebuild) based on
              the actual fragmentation percentage -- not guessing.
===============================================================================
*/

USE MusicStreamDB;
GO

-- ============================================================================
-- 1. Churn some data so there's real fragmentation to find
--    (repeated inserts/deletes on an indexed column fragment the index)
-- ============================================================================

DECLARE @i INT = 0;
WHILE @i < 200
BEGIN
    INSERT INTO music.PlayHistory (UserID, SongID, PlayedAt, DurationPlayedSeconds)
    VALUES (
        (ABS(CHECKSUM(NEWID())) % 500) + 1,
        (ABS(CHECKSUM(NEWID())) % 100) + 1,
        DATEADD(MINUTE, -@i, SYSDATETIME()),
        (ABS(CHECKSUM(NEWID())) % 240) + 30
    );
    SET @i += 1;
END;
GO

DELETE FROM music.PlayHistory WHERE PlayID % 3 = 0;
GO

-- ============================================================================
-- 2. Check fragmentation on all indexes in the music schema
-- ============================================================================

SELECT
    OBJECT_SCHEMA_NAME(ips.object_id)  AS SchemaName,
    OBJECT_NAME(ips.object_id)         AS TableName,
    i.name                             AS IndexName,
    ips.index_type_desc,
    ips.avg_fragmentation_in_percent,
    ips.page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ips
JOIN sys.indexes i
    ON ips.object_id = i.object_id AND ips.index_id = i.index_id
WHERE OBJECT_SCHEMA_NAME(ips.object_id) = 'music'
    AND ips.page_count > 0
ORDER BY ips.avg_fragmentation_in_percent DESC;
GO

-- ============================================================================
-- 3. The standard DBA decision rule:
--      < 5%      -> leave it alone
--      5% - 30%  -> REORGANIZE (cheap, online, doesn't rebuild statistics)
--      > 30%     -> REBUILD (heavier, rebuilds the index from scratch)
-- ============================================================================

-- Reorganize example
ALTER INDEX IX_PlayHistory_UserID_PlayedAt ON music.PlayHistory REORGANIZE;
GO

-- Rebuild example (also updates statistics as a side effect)
ALTER INDEX IX_PlayHistory_SongID ON music.PlayHistory REBUILD;
GO

-- Rebuild ALL indexes on a table at once
-- ALTER INDEX ALL ON music.PlayHistory REBUILD;

-- ============================================================================
-- 4. Update statistics explicitly (separate from index rebuilds)
-- ============================================================================

UPDATE STATISTICS music.PlayHistory;
GO

-- ============================================================================
-- 5. Re-check fragmentation to confirm the fix worked
-- ============================================================================

SELECT
    i.name AS IndexName,
    ips.avg_fragmentation_in_percent
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('music.PlayHistory'), NULL, NULL, 'LIMITED') ips
JOIN sys.indexes i ON ips.object_id = i.object_id AND ips.index_id = i.index_id
WHERE ips.page_count > 0;
GO
