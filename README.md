# MusicStream DB — SQL Server DBA Practice Project

A self-contained SQL Server database project modeling a fictional music
streaming service, built to practice and demonstrate core Database
Engineer / DBA responsibilities: schema design, indexing, backup &
recovery, security, performance tuning, and automated maintenance.

Built as a hands-on learning project while transitioning from PostgreSQL
to SQL Server for a Database Engineer role.

## Why this project exists

Reading about DBA concepts and actually doing them under realistic
conditions are very different skills. This project runs the full loop —
design a schema, load it with data at a meaningful scale, then perform
the same operational tasks a production DBA does regularly: backups,
restores, index maintenance, permission setup, blocking resolution, and
scheduled automation.

## Stack

- **SQL Server 2022** (Developer Edition), running in Docker
- **Ubuntu 24.04** host
- **Azure Data Studio** as the primary client

## Schema overview

All objects live under a dedicated `music` schema (rather than `dbo`) to
practice schema-level organization.

| Table | Purpose |
|---|---|
| `Genres` | Reference table for music genres |
| `SubscriptionPlans` | Free / Standard / Premium / Family tiers |
| `Artists` | Artist catalog |
| `Albums` | Albums, linked to artists and genres |
| `Songs` | Individual tracks, linked to albums |
| `Users` | App users |
| `Subscriptions` | User subscription history (with a computed `IsActive` column) |
| `Playlists` | User-created playlists |
| `PlaylistSongs` | Many-to-many: songs within playlists |
| `PlayHistory` | Every play event — the largest, most query-heavy table |
| `Likes` | Many-to-many: users liking songs |

At seed-data scale: ~500 users, ~30 artists worth of albums/songs, and
~25,000 play history rows — enough to make indexing and query tuning
exercises meaningful rather than trivial.

## Project structure

```
musicstream-db-project/
├── schema/
│   ├── 01_create_database.sql      # DB creation, FULL recovery model
│   ├── 02_create_tables.sql        # Schema + all tables, constraints, FKs
│   └── 03_indexes.sql              # Non-clustered, composite, filtered indexes
├── data/
│   └── 04_seed_data.sql            # Set-based bulk data generation
├── dba-tasks/
│   ├── 05_backup_restore.sql       # Full/diff/log backup + point-in-time restore drill
│   ├── 06_security_permissions.sql # Login → User → Role → Permission chain
│   ├── 07_maintenance_indexing.sql # Fragmentation detection, rebuild vs reorganize
│   ├── 08_monitoring_blocking.sql  # Blocking simulation + core monitoring DMVs
│   └── 09_agent_jobs.sql           # Scheduled nightly maintenance via SQL Agent
└── docs/
    └── PROJECT_LOG.md              # Dated log of tasks performed and what was learned
```

## Setup

### 1. Run SQL Server in Docker

```bash
docker run -e "ACCEPT_EULA=Y" \
  -e "MSSQL_SA_PASSWORD=YourStr0ngP@ss1" \
  -e "MSSQL_PID=Developer" \
  -p 1433:1433 \
  -v mssql-data:/var/opt/mssql \
  --name mssql-dev \
  --restart unless-stopped \
  -d mcr.microsoft.com/mssql/server:2022-latest
```

Confirm it's ready:

```bash
docker logs mssql-dev | grep -i "ready for client"
```

### 2. Connect with Azure Data Studio

- Server: `localhost,1433`
- Authentication: SQL Login (`sa`)
- Trust server certificate: enabled

### 3. Run the scripts, in order

1. `schema/01_create_database.sql`
2. `schema/02_create_tables.sql`
3. `schema/03_indexes.sql`
4. `data/04_seed_data.sql`

Then work through `dba-tasks/` in numeric order — each one is a
self-contained exercise with instructions in its header comment.

## DBA skills demonstrated

- [x] Schema design with proper constraints, computed columns, and referential integrity
- [x] Set-based bulk data generation (tally-table technique, not row-by-row loops)
- [x] Index design: composite, covering (`INCLUDE`), and filtered indexes
- [x] Full / differential / transaction log backup strategy
- [x] Point-in-time restore using the backup log chain
- [x] Login → database user → schema-level permission setup, least-privilege pattern
- [x] Index fragmentation detection and the reorganize-vs-rebuild decision
- [x] Blocking detection and resolution using DMVs
- [x] Missing-index and index-usage analysis
- [x] Automated maintenance via SQL Server Agent jobs

## Notes on data

All artist, album, and song names are fictional and generated for this
project — no real catalog data or copyrighted content is used, so this
is safe to publish and share publicly.

## Author

Nure Jannat — Junior Database Engineer, building production-level SQL
Server proficiency alongside PostgreSQL, MySQL, and MongoDB experience.
