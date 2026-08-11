/*
===============================================================================
 Script:      03_indexes.sql
 Purpose:     Adds non-clustered indexes for the query patterns a music
              streaming app would actually run, and demonstrates a few
              indexing concepts worth knowing as a DBA.

 Key lesson:  SQL Server does NOT automatically index foreign key columns
              (same as PostgreSQL). Every FK column below that's used in
              joins or lookups gets an explicit index -- forgetting this is
              one of the most common causes of slow joins in production.
===============================================================================
*/

USE MusicStreamDB;
GO

-- FK lookup indexes ------------------------------------------------------------
-- Speeds up joins like "all albums by this artist", "all songs on this album"

CREATE NONCLUSTERED INDEX IX_Albums_ArtistID   ON music.Albums(ArtistID);
CREATE NONCLUSTERED INDEX IX_Albums_GenreID    ON music.Albums(GenreID);
CREATE NONCLUSTERED INDEX IX_Songs_AlbumID     ON music.Songs(AlbumID);
CREATE NONCLUSTERED INDEX IX_Subscriptions_UserID ON music.Subscriptions(UserID);
CREATE NONCLUSTERED INDEX IX_Subscriptions_PlanID ON music.Subscriptions(PlanID);
CREATE NONCLUSTERED INDEX IX_Playlists_UserID  ON music.Playlists(UserID);
GO

-- Composite index: the most common real query is
-- "this user's play history, most recent first"
CREATE NONCLUSTERED INDEX IX_PlayHistory_UserID_PlayedAt
    ON music.PlayHistory(UserID, PlayedAt DESC)
    INCLUDE (SongID, DurationPlayedSeconds);
GO

-- Index to support "most played songs" style aggregate queries
CREATE NONCLUSTERED INDEX IX_PlayHistory_SongID
    ON music.PlayHistory(SongID);
GO

-- Filtered index: only indexes rows where the subscription is currently active.
-- Smaller index, faster for the extremely common "who is an active subscriber"
-- query, and a good example of a SQL Server feature with no direct
-- PostgreSQL equivalent (Postgres has partial indexes, which are similar --
-- worth comparing the two syntaxes).
CREATE NONCLUSTERED INDEX IX_Subscriptions_Active
    ON music.Subscriptions(UserID)
    WHERE EndDate IS NULL;
GO

-- Unique-ish lookup support (Email/Username already UNIQUE constraints,
-- which create their own indexes automatically -- nothing extra needed there).

PRINT 'Indexes created. Use dba-tasks/07_maintenance_indexing.sql to inspect fragmentation later.';
GO
