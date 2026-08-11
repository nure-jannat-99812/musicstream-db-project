/*
===============================================================================
 Script:      02_create_tables.sql
 Purpose:     Creates the core schema and tables for MusicStreamDB.
 Notes:       - Objects live in a dedicated 'music' schema rather than dbo,
                to practice schema-level organization and permission grants.
              - Uses a mix of constraint types (PK, FK, CHECK, DEFAULT,
                computed column, UNIQUE) so most common table features
                are represented somewhere in this project.
===============================================================================
*/

USE MusicStreamDB;
GO

CREATE SCHEMA music AUTHORIZATION dbo;
GO

-- Reference tables -----------------------------------------------------------

CREATE TABLE music.Genres (
    GenreID     INT IDENTITY(1,1) PRIMARY KEY,
    GenreName   VARCHAR(50) NOT NULL UNIQUE
);
GO

CREATE TABLE music.SubscriptionPlans (
    PlanID          INT IDENTITY(1,1) PRIMARY KEY,
    PlanName        VARCHAR(50) NOT NULL UNIQUE,
    MonthlyPrice    DECIMAL(6,2) NOT NULL CHECK (MonthlyPrice >= 0)
);
GO

-- Catalog tables ---------------------------------------------------------------

CREATE TABLE music.Artists (
    ArtistID    INT IDENTITY(1,1) PRIMARY KEY,
    ArtistName  VARCHAR(150) NOT NULL,
    Country     VARCHAR(60) NULL,
    FormedYear  SMALLINT NULL CHECK (FormedYear BETWEEN 1900 AND 2100)
);
GO

CREATE TABLE music.Albums (
    AlbumID     INT IDENTITY(1,1) PRIMARY KEY,
    Title       VARCHAR(200) NOT NULL,
    ArtistID    INT NOT NULL FOREIGN KEY REFERENCES music.Artists(ArtistID),
    GenreID     INT NULL FOREIGN KEY REFERENCES music.Genres(GenreID),
    ReleaseDate DATE NOT NULL
);
GO

CREATE TABLE music.Songs (
    SongID          INT IDENTITY(1,1) PRIMARY KEY,
    Title           VARCHAR(200) NOT NULL,
    AlbumID         INT NOT NULL FOREIGN KEY REFERENCES music.Albums(AlbumID),
    TrackNumber     TINYINT NOT NULL,
    DurationSeconds SMALLINT NOT NULL CHECK (DurationSeconds > 0)
);
GO

-- User tables ------------------------------------------------------------------

CREATE TABLE music.Users (
    UserID      INT IDENTITY(1,1) PRIMARY KEY,
    Username    VARCHAR(50) NOT NULL UNIQUE,
    Email       VARCHAR(150) NOT NULL UNIQUE,
    Country     VARCHAR(60) NULL,
    SignupDate  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

CREATE TABLE music.Subscriptions (
    SubscriptionID  INT IDENTITY(1,1) PRIMARY KEY,
    UserID          INT NOT NULL FOREIGN KEY REFERENCES music.Users(UserID),
    PlanID          INT NOT NULL FOREIGN KEY REFERENCES music.SubscriptionPlans(PlanID),
    StartDate       DATE NOT NULL,
    EndDate         DATE NULL,
    -- Computed column: demonstrates derived/calculated columns in SQL Server
    IsActive AS (CASE WHEN EndDate IS NULL OR EndDate > CAST(GETDATE() AS DATE)
                       THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END) PERSISTED
);
GO

CREATE TABLE music.Playlists (
    PlaylistID      INT IDENTITY(1,1) PRIMARY KEY,
    UserID          INT NOT NULL FOREIGN KEY REFERENCES music.Users(UserID),
    PlaylistName    VARCHAR(100) NOT NULL,
    CreatedDate     DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    IsPublic        BIT NOT NULL DEFAULT 0
);
GO

CREATE TABLE music.PlaylistSongs (
    PlaylistID  INT NOT NULL FOREIGN KEY REFERENCES music.Playlists(PlaylistID),
    SongID      INT NOT NULL FOREIGN KEY REFERENCES music.Songs(SongID),
    Position    SMALLINT NOT NULL,
    AddedDate   DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (PlaylistID, SongID)
);
GO

CREATE TABLE music.PlayHistory (
    PlayID                  BIGINT IDENTITY(1,1) PRIMARY KEY,
    UserID                  INT NOT NULL FOREIGN KEY REFERENCES music.Users(UserID),
    SongID                  INT NOT NULL FOREIGN KEY REFERENCES music.Songs(SongID),
    PlayedAt                DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    DurationPlayedSeconds   SMALLINT NOT NULL CHECK (DurationPlayedSeconds >= 0)
);
GO

CREATE TABLE music.Likes (
    UserID  INT NOT NULL FOREIGN KEY REFERENCES music.Users(UserID),
    SongID  INT NOT NULL FOREIGN KEY REFERENCES music.Songs(SongID),
    LikedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (UserID, SongID)
);
GO

PRINT 'All music schema tables created.';
GO
