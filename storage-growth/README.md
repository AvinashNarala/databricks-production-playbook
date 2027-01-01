# Storage Growth: OPTIMIZE and VACUUM Discipline

A Delta table can look small in your head and huge on the bill. I have written about a table people thought of as roughly 35GB that had grown toward 400GB in storage. The rows were not the whole story. Old file versions were.

Every update, delete, MERGE and compaction writes new files and marks old files as removed in the transaction log. The removed files stay in storage so time travel and concurrent readers keep working. Storage only comes back when those files age past the retention window and VACUUM deletes them.

## The two commands do different jobs

| Command | What it does | What it does not do |
| --- | --- | --- |
| `OPTIMIZE` | Compacts many small files into fewer, larger files. With liquid clustering or ZORDER it also reorders data for filtering. | It does not delete the files it replaced. Right after OPTIMIZE, storage usually goes up, not down. |
| `VACUUM` | Physically deletes files that no table version inside the retention window references, and that were removed longer ago than that window. | It does not compact small files, fix clustering, or speed up scans by itself. |

Running only OPTIMIZE on a schedule, with no VACUUM, is a reliable way to grow storage. Running only VACUUM leaves the small file problem untouched.

## Retention is the dial

- The default retention window is 7 days, set by the table property `delta.deletedFileRetentionDuration`.
- On current Databricks runtimes, change the window through that table property, not through a `RETAIN` clause on VACUUM. Older examples online still show `RETAIN n HOURS`, so check your runtime before copying them.
- A longer window means a longer time travel safety net and more storage held. A shorter window reclaims storage sooner and cuts the recovery window. Databricks recommends at least 7 days.
- Separately, `delta.logRetentionDuration` defaults to 30 days and controls how far back table history is kept. It is not the file deletion window.

Set retention from your recovery need, not from habit. If nobody can restore from more than 7 days back, a 30 day window is paid storage with no stated purpose. If compliance needs 30 days of time travel, say so in the table properties and budget for it.

## Failure modes worth naming

- **OPTIMIZE without VACUUM.** Compaction keeps succeeding, queries may improve, and the storage bill keeps climbing because every replaced file is still sitting there.
- **VACUUM with a long retention nobody chose.** The job runs green every day and deletes almost nothing, because the window was raised once for an incident and never revisited.
- **VACUUM too aggressively.** Shortening retention below what long running jobs or time travel reads need can break readers still pointing at old files. Delta has a safety check for this. Disabling it in production to win back storage is trading correctness for space.
- **Blaming row growth first.** Before redesigning a table, compare live size with total storage. `DESCRIBE DETAIL` shows current file count and size. A large gap between that and the storage bill points at removed files waiting on retention, not at new data.
- **Assuming predictive optimization covers every table.** If predictive optimization is enabled for a Unity Catalog managed table, Databricks runs OPTIMIZE and VACUUM automatically. External tables and tables outside that coverage still need your own schedule. Confirm coverage per table instead of assuming it.

## Example

[storage_growth.sql](storage_growth.sql) covers five steps:

1. Inspect the table with `DESCRIBE DETAIL` to see live file count and size.
2. Check the current retention properties with `SHOW TBLPROPERTIES` before changing anything.
3. Compact with `OPTIMIZE`, scoped with a `WHERE` clause when only recent data changed.
4. Preview cleanup with `VACUUM ... DRY RUN` so you see what would be deleted before deleting it.
5. Run `VACUUM` on a schedule, and set `delta.deletedFileRetentionDuration` explicitly when your recovery need differs from the 7 day default.

## Checklist for a table that keeps growing

- What is the live size from `DESCRIBE DETAIL`, and what is total storage for the table location? How big is the gap?
- When did OPTIMIZE last run, and when did VACUUM last run? Check `DESCRIBE HISTORY` instead of trusting the schedule.
- What is `delta.deletedFileRetentionDuration` set to, and who chose that value for what recovery need?
- Is predictive optimization actually enabled for this table, or is maintenance supposed to come from a job?
- How often do MERGE, update or delete operations rewrite files on this table? High rewrite frequency plus long retention is the growth formula.
- After a VACUUM, did storage actually drop? If not, the files were probably still inside the retention window.

## Questions to ask before blaming the data

- Is this growth new rows, or old versions of the same rows?
- Did OPTIMIZE run without a matching VACUUM discipline?
- Is retention longer than any recovery process that actually exists?
- Who owns maintenance for this table: predictive optimization, a scheduled job, or nobody?

References: Databricks documentation, "Optimize data file layout" and "Remove unused data files with vacuum", docs.databricks.com.
