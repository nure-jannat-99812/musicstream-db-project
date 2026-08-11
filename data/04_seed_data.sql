/*
===============================================================================
 Script:      04_seed_data.sql
 Purpose:     Populates MusicStreamDB with enough data to make indexing,
              query tuning, and backup practice meaningful (not just an
              empty schema).

 Technique note: Users and PlayHistory are generated using a set-based
 "tally table" approach (a numbers table joined against itself) instead of
 a WHILE loop. This is the standard production pattern for bulk-generating
 rows in T-SQL -- it's dramatically faster than row-by-row loops and is
 worth knowing as a technique on its own, separate from this project.
===============================================================================
*/

USE MusicStreamDB;
GO

-- Reference data -----------------------------------------------------------

INSERT INTO music.Genres (GenreName) VALUES
('Pop'), ('Rock'), ('Hip-Hop'), ('Electronic'), ('Jazz'),
('Classical'), ('R&B'), ('Country'), ('Indie'), ('Reggae');
GO

INSERT INTO music.SubscriptionPlans (PlanName, MonthlyPrice) VALUES
('Free', 0.00),
('Standard', 4.99),
('Premium', 9.99),
('Family', 14.99);
GO

-- Artists, albums, songs -----------------------------------------------------
-- Fictional catalog data (not real artists/tracks) to keep this project
-- copyright-clean and safe to publish publicly on GitHub.

INSERT INTO music.Artists (ArtistName, Country, FormedYear) VALUES
('Neon Horizon', 'USA', 2015),
('The Faded Signals', 'UK', 2010),
('Crimson Static', 'Canada', 2018),
('Echo District', 'Australia', 2012),
('Velvet Cascade', 'Germany', 2016),
('Midnight Fracture', 'Sweden', 2014),
('Paper Lantern Society', 'Japan', 2019),
('Glass Orchard', 'USA', 2009),
('Copper Wire Choir', 'Ireland', 2017),
('Tidewater Drift', 'New Zealand', 2013);
GO

-- 2-3 albums per artist
INSERT INTO music.Albums (Title, ArtistID, GenreID, ReleaseDate)
SELECT
    a.ArtistName + ' - ' + t.AlbumSuffix,
    a.ArtistID,
    ((a.ArtistID + n.n) % 10) + 1,
    DATEADD(DAY, - (a.ArtistID * 137 + n.n * 41), CAST(GETDATE() AS DATE))
FROM music.Artists a
CROSS APPLY (VALUES (1,'Debut'), (2,'Sophomore'), (3,'Live Sessions')) AS t(n, AlbumSuffix)
CROSS APPLY (VALUES (t.n)) AS n(n)
WHERE t.n <= 3;
GO

-- 8-12 songs per album
;WITH Tally AS (
    SELECT TOP (12) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS TrackNumber
    FROM sys.all_objects
)
INSERT INTO music.Songs (Title, AlbumID, TrackNumber, DurationSeconds)
SELECT
    al.Title + ' - Track ' + CAST(tl.TrackNumber AS VARCHAR(2)),
    al.AlbumID,
    tl.TrackNumber,
    150 + ((al.AlbumID * 17 + tl.TrackNumber * 23) % 180) -- 150-330 seconds
FROM music.Albums al
CROSS JOIN Tally tl
WHERE tl.TrackNumber <= 8 + (al.AlbumID % 5); -- varies 8-12 tracks
GO

-- Users --------------------------------------------------------------------
-- Generates 500 users using a tally table (set-based, no loop).

;WITH Tally AS (
    SELECT TOP (500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO music.Users (Username, Email, Country, SignupDate)
SELECT
    'user' + CAST(n AS VARCHAR(10)),
    'user' + CAST(n AS VARCHAR(10)) + '@example.com',
    CASE (n % 8)
        WHEN 0 THEN 'Bangladesh' WHEN 1 THEN 'USA' WHEN 2 THEN 'UK'
        WHEN 3 THEN 'India' WHEN 4 THEN 'Germany' WHEN 5 THEN 'Canada'
        WHEN 6 THEN 'Japan' ELSE 'Australia'
    END,
    DATEADD(DAY, -(n * 3 % 900), CAST(GETDATE() AS DATE))
FROM Tally;
GO

-- Subscriptions: every user gets one, ~70% currently active
INSERT INTO music.Subscriptions (UserID, PlanID, StartDate, EndDate)
SELECT
    u.UserID,
    ((u.UserID % 4) + 1),
    DATEADD(DAY, -(u.UserID % 400), CAST(GETDATE() AS DATE)),
    CASE WHEN u.UserID % 10 < 7 THEN NULL
         ELSE DATEADD(DAY, (u.UserID % 60), CAST(GETDATE() AS DATE))
    END
FROM music.Users u;
GO

-- Playlists: every user gets 3 (predictable volume, good for practice queries)
INSERT INTO music.Playlists (UserID, PlaylistName, IsPublic)
SELECT u.UserID, p.PlaylistName, p.IsPublic
FROM music.Users u
CROSS APPLY (VALUES
    ('My Favorites', 1),
    ('Late Night Mix', 0),
    ('Workout', 1)
) AS p(PlaylistName, IsPublic);
GO

-- Playlist songs: 5-10 random-ish songs per playlist
INSERT INTO music.PlaylistSongs (PlaylistID, SongID, Position)
SELECT pl.PlaylistID, s.SongID, ROW_NUMBER() OVER (PARTITION BY pl.PlaylistID ORDER BY s.SongID)
FROM music.Playlists pl
CROSS APPLY (
    SELECT TOP (5 + (pl.PlaylistID % 6)) SongID
    FROM music.Songs
    ORDER BY (SongID * 131 + pl.PlaylistID * 7) % 9973
) AS s;
GO

-- Play history: ~50 plays per user, spread over the last 90 days
;WITH Tally AS (
    SELECT TOP (50) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects
)
INSERT INTO music.PlayHistory (UserID, SongID, PlayedAt, DurationPlayedSeconds)
SELECT
    u.UserID,
    ((u.UserID * 13 + t.n * 29) % (SELECT MAX(SongID) FROM music.Songs)) + 1,
    DATEADD(MINUTE, -(t.n * 97 + u.UserID), SYSDATETIME()),
    60 + ((u.UserID + t.n) % 240)
FROM music.Users u
CROSS JOIN Tally t;
GO

-- Likes: ~10 per user
;WITH Tally AS (
    SELECT TOP (10) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects
)
INSERT INTO music.Likes (UserID, SongID, LikedAt)
SELECT DISTINCT
    u.UserID,
    ((u.UserID * 7 + t.n * 19) % (SELECT MAX(SongID) FROM music.Songs)) + 1,
    DATEADD(DAY, -(t.n * 3), SYSDATETIME())
FROM music.Users u
CROSS JOIN Tally t;
GO

PRINT 'Seed data loaded:';
SELECT 'Genres' AS TableName, COUNT(*) AS RowCount FROM music.Genres
UNION ALL SELECT 'Artists', COUNT(*) FROM music.Artists
UNION ALL SELECT 'Albums', COUNT(*) FROM music.Albums
UNION ALL SELECT 'Songs', COUNT(*) FROM music.Songs
UNION ALL SELECT 'Users', COUNT(*) FROM music.Users
UNION ALL SELECT 'Subscriptions', COUNT(*) FROM music.Subscriptions
UNION ALL SELECT 'Playlists', COUNT(*) FROM music.Playlists
UNION ALL SELECT 'PlaylistSongs', COUNT(*) FROM music.PlaylistSongs
UNION ALL SELECT 'PlayHistory', COUNT(*) FROM music.PlayHistory
UNION ALL SELECT 'Likes', COUNT(*) FROM music.Likes;
GO
