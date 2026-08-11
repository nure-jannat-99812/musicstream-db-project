# Project Log

A running log of work done on this project. Kept as evidence of process,
not just a finished result — useful for interviews when someone asks
"walk me through how you approached this."

Update each entry as you actually complete the task. Delete this
instruction block once you start filling it in for real.

---

## Template for each entry

```
### YYYY-MM-DD — Task name

**What I did:**
Brief description of the task.

**What I learned / found interesting:**
Any concept that clicked, or surprised you compared to PostgreSQL.

**Issues hit and how I solved them:**
Real problems are the most valuable part of this log — don't skip them.
```

---

### Example entry (replace with your own)

### 2026-08-11 — Environment setup

**What I did:**
Set up SQL Server 2022 in Docker on Ubuntu 24.04, connected via Azure
Data Studio, restored the AdventureWorks2022 sample database to verify
the environment end-to-end.

**What I learned / found interesting:**
SQL Server only applies `MSSQL_SA_PASSWORD` on the container's first
initialization — restarting the container with a new password value
doesn't change anything if the data volume already exists.

**Issues hit and how I solved them:**
Initial SA login failed. Isolated the problem by testing the login
directly with `sqlcmd` inside the container (bypassing Azure Data
Studio), which confirmed it was a credentials issue, not a networking
or client-tool issue. Root cause: the `!` character in the password was
mangled by bash before it reached Docker. Fixed by removing the
container and volume, and recreating with a password containing no
bash-sensitive characters.

---

<!-- Add your real entries below this line -->
