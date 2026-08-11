/*
===============================================================================
 Script:      06_security_permissions.sql
 Task:        Login -> User -> Role -> Permission chain
 DBA skill:   Setting up least-privilege access, the way you'd onboard a new
              team member (e.g. an analyst who should only read data, or a
              service account for an app that should only read/write, never
              DROP or ALTER).
===============================================================================
*/

USE master;
GO

-- ============================================================================
-- 1. Create server-level logins
-- ============================================================================

CREATE LOGIN app_service_user WITH PASSWORD = 'AppS3rviceP@ss1';
CREATE LOGIN readonly_analyst WITH PASSWORD = 'Rea1OnlyP@ss1';
GO

-- ============================================================================
-- 2. Map logins to database-level users
-- ============================================================================

USE MusicStreamDB;
GO

CREATE USER app_service_user FOR LOGIN app_service_user;
CREATE USER readonly_analyst FOR LOGIN readonly_analyst;
GO

-- ============================================================================
-- 3. Grant permissions -- least privilege for each role
-- ============================================================================

-- App service account: needs to read and write data, but never change schema
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::music TO app_service_user;
GO

-- Analyst: read-only, full stop
GRANT SELECT ON SCHEMA::music TO readonly_analyst;
GO

-- ============================================================================
-- 4. Verify the analyst genuinely cannot write -- even through a view
-- ============================================================================

CREATE VIEW music.vw_ActiveUsers AS
SELECT u.UserID, u.Username, u.Country, s.PlanID
FROM music.Users u
JOIN music.Subscriptions s ON s.UserID = u.UserID
WHERE s.IsActive = 1;
GO

GRANT SELECT ON music.vw_ActiveUsers TO readonly_analyst;
GO

-- Run this block AS the readonly_analyst login (open a new ADS connection
-- using that login/password) to prove the restriction actually works:
--
--   SELECT * FROM music.vw_ActiveUsers;                 -- should succeed
--   UPDATE music.Users SET Country = 'Nowhere' WHERE UserID = 1;  -- should FAIL
--   DELETE FROM music.Songs WHERE SongID = 1;            -- should FAIL

-- ============================================================================
-- 5. Check what you've set up
-- ============================================================================

SELECT
    dp.class_desc,
    dp.permission_name,
    dp.state_desc,
    USER_NAME(dp.grantee_principal_id) AS GrantedTo,
    OBJECT_SCHEMA_NAME(dp.major_id) AS SchemaName
FROM sys.database_permissions dp
WHERE USER_NAME(dp.grantee_principal_id) IN ('app_service_user', 'readonly_analyst');
GO

-- ============================================================================
-- Cleanup (run only if you want to remove these practice logins/users)
-- ============================================================================

-- USE MusicStreamDB;
-- DROP VIEW IF EXISTS music.vw_ActiveUsers;
-- DROP USER IF EXISTS app_service_user;
-- DROP USER IF EXISTS readonly_analyst;
-- USE master;
-- DROP LOGIN app_service_user;
-- DROP LOGIN readonly_analyst;
