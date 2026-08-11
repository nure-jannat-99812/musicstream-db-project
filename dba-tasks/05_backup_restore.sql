/*
===============================================================================
 Script:      05_backup_restore.sql
 Task:        Backup & Point-in-Time Restore Drill
 DBA skill:   Full / Differential / Transaction Log backups, and restoring
              a database to a specific point in time using the log chain.

 How to run this as a real drill (don't just read it -- do it):
   1. Run Section 1 (backups) as-is.
   2. Run Section 2 to simulate accidental data loss.
   3. Run Section 3 to restore back to right before the "disaster".
   4. Verify the restored data matches what you expected.

 Adjust the file paths below if your container uses a different volume path.
===============================================================================
*/

USE master;
GO

-- Make sure the backup folder exists inside the container first (run on host):
--   docker exec -it mssql-dev mkdir -p /var/opt/mssql/backup

DECLARE @BackupPath NVARCHAR(200) = '/var/opt/mssql/backup/';

-- ============================================================================
-- SECTION 1: Take a full backup, make changes, take a differential + log backup
-- ============================================================================

BACKUP DATABASE MusicStreamDB
TO DISK = '/var/opt/mssql/backup/MusicStreamDB_Full.bak'
WITH INIT, NAME = 'MusicStreamDB-Full Backup';
GO

-- Simulate normal activity after the full backup
USE MusicStreamDB;
INSERT INTO music.Users (Username, Email, Country)
VALUES ('checkpoint_user_1', 'checkpoint1@example.com', 'Bangladesh');
GO

BACKUP DATABASE MusicStreamDB
TO DISK = '/var/opt/mssql/backup/MusicStreamDB_Diff.bak'
WITH DIFFERENTIAL, INIT, NAME = 'MusicStreamDB-Differential Backup';
GO

-- More activity after the differential
INSERT INTO music.Users (Username, Email, Country)
VALUES ('checkpoint_user_2', 'checkpoint2@example.com', 'Bangladesh');
GO

BACKUP LOG MusicStreamDB
TO DISK = '/var/opt/mssql/backup/MusicStreamDB_Log1.trn'
WITH INIT, NAME = 'MusicStreamDB-Log Backup 1';
GO

-- Record this timestamp -- you'll restore to just before the "disaster" below
SELECT SYSDATETIME() AS SafeRestorePoint;
GO

-- Simulate a bit more activity, then the "disaster"
INSERT INTO music.Users (Username, Email, Country)
VALUES ('user_about_to_be_lost', 'lost@example.com', 'Bangladesh');
GO

-- ============================================================================
-- SECTION 2: Simulate the disaster (accidental delete / drop)
-- ============================================================================

-- Uncomment to actually simulate it:
-- USE master;
-- ALTER DATABASE MusicStreamDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
-- DROP DATABASE MusicStreamDB;
-- GO

-- ============================================================================
-- SECTION 3: Restore -- Full, then Differential, then Log, in that order
-- ============================================================================

-- Take one final "tail log" backup capturing anything since the last log backup
-- (skip this if the database was already dropped in Section 2 -- there's nothing
-- to back up from a dropped database, this step only applies to a database
-- that's still online but you want to restore to an earlier point anyway)

USE master;
GO

RESTORE DATABASE MusicStreamDB
FROM DISK = '/var/opt/mssql/backup/MusicStreamDB_Full.bak'
WITH NORECOVERY, REPLACE;
GO

RESTORE DATABASE MusicStreamDB
FROM DISK = '/var/opt/mssql/backup/MusicStreamDB_Diff.bak'
WITH NORECOVERY;
GO

-- Option A: restore the full log backup (brings DB fully up to date)
RESTORE LOG MusicStreamDB
FROM DISK = '/var/opt/mssql/backup/MusicStreamDB_Log1.trn'
WITH RECOVERY;
GO

-- Option B (point-in-time instead): replace the RESTORE LOG above with this,
-- using the SafeRestorePoint timestamp captured earlier, to demonstrate
-- restoring to an exact moment rather than "all the way to the latest log":
--
-- RESTORE LOG MusicStreamDB
-- FROM DISK = '/var/opt/mssql/backup/MusicStreamDB_Log1.trn'
-- WITH RECOVERY, STOPAT = '2026-08-11T12:00:00';  -- use your recorded timestamp

-- ============================================================================
-- SECTION 4: Verify
-- ============================================================================

USE MusicStreamDB;
SELECT Username, SignupDate FROM music.Users
WHERE Username LIKE 'checkpoint%' OR Username = 'user_about_to_be_lost'
ORDER BY UserID;
GO

-- If you restored with Option A: all 3 checkpoint/lost users should be present.
-- If you restored with Option B (STOPAT before the disaster insert):
-- only the checkpoint users should be present, NOT 'user_about_to_be_lost'.
-- That's the whole point of point-in-time recovery -- try both and compare.
