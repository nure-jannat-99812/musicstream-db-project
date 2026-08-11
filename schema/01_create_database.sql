/*
===============================================================================
 Script:      01_create_database.sql
 Purpose:     Creates the MusicStreamDB database used throughout this project.
 Notes:       - Drops and recreates the DB if it already exists (safe to re-run
                while practicing).
              - Recovery model is set to FULL so we can practice full,
                differential, and transaction log backups later
                (see dba-tasks/05_backup_restore.sql).
===============================================================================
*/

USE master;
GO

IF DB_ID('MusicStreamDB') IS NOT NULL
BEGIN
    ALTER DATABASE MusicStreamDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MusicStreamDB;
END
GO

CREATE DATABASE MusicStreamDB;
GO

ALTER DATABASE MusicStreamDB SET RECOVERY FULL;
GO

PRINT 'MusicStreamDB created with FULL recovery model.';
GO
