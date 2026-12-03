# Pilot: back up LDR-HDD----0009 to Google Drive

Pilot for the Google Drive Backup SOP (section 6 and Appendix A). The drive is
LDR-HDD----0009, "MY PASSPORT 2 Tera Blac", mounted on the Mac as
`/Volumes/2 Tera Blac`.

Run every command from the repo root so `excludes.txt` is found. Add `--dry-run`
the first time: it shows what would be copied and copies nothing. No secrets
live in this folder; the rclone sign-in is in `~/.config/rclone/rclone.conf`.

Use only `rclone copy` and `rclone check` on the archive. Never `sync`, `move`,
`delete` or `purge`.

## What is on the drive

Full-depth rescan (Auto mode), 3 Dec 2026: 25,262 files, 1.23 TB, folders down
to level 11. The earlier 4-level index showed only 313 GB.

| Folder on the drive | Size | Plan |
| --- | --- | --- |
| `Micro Learning` | 914 GB | Project, kickoff Dec 2021, so it goes under `2021`. `MICROLEARNING` 612 GB, `Pasha Folder` 236 GB (about 117 GB of it Final Cut cache), `PTJB` 34 GB, `Harland Rendered` 14 GB, `RNDR` 9 GB, others small |
| `Backup/Lingga` | 245 GB | An editor's Final Cut backup. Owner must say which project(s) and year |
| `Megim` | 15 GB | Project, June 2022, goes under `2022` |
| `TRAILER QODRAT` | 3.5 GB | Single trailer file, 2022 |
| Four stock music folders | about 0.1 GB | Shared music library, owner to decide |
| `backup imac rita` | 54 GB | **Out of scope**: a computer backup (Downloads, Desktop, Documents). GA/HR to decide |
| `scan-drive.*`, `README.md`, scanner zip, old `file-index-*.json` | tiny | Scanner kit, excluded |

In scope that is about 1.18 TB, of which about 146 GB is Final Cut and Adobe
cache that `excludes.txt` leaves out. The drive shows 1.81 TB used, so about
576 GB is not in the index. Most of it is probably the five Final Cut
`Render Files/High Quality Media` folders the scan gave up on (listed in the
scan's `-skipped.txt`); confirm with `rclone size` below before copying.

At Google's cap of about 750 GB per user per day, expect at least two nights.

The drive's data is almost all unique. Emptying it leaves Google Drive as the
only copy, so keep the drive until the retention rule allows wiping it (SOP
section 3, principle 1).

## Before copying

1. Upload the full-depth File Index to the drive's Storage Unit page (the
   rescan's `file-index-*.json`).
2. Ask each project owner which of `01_ASSET`, `02_WORKING FILE` and
   `03_OUTPUT` (and GRAPHIC / VIDEO inside the last two) every subfolder
   belongs in. Until they answer, use the staging approach below.
3. Measure what will really be copied (read-only, takes a few minutes per
   folder):

```bash
rclone size "/Volumes/2 Tera Blac/Micro Learning" --exclude-from excludes.txt
```

## Staging approach (recommended for the pilot)

Copy each project into a `_TO SORT` folder, verify it, then sort it into the
real structure inside Google Drive (moving files inside one shared drive is
instant and copies nothing). Verify first, because after sorting the paths no
longer match the source.

```bash
# 1. Dry run
rclone copy "/Volumes/2 Tera Blac/Micro Learning" "gdrive:2021/MICRO LEARNING/_TO SORT" \
  --exclude-from excludes.txt --dry-run -v

# 2. Real copy (resume by running it again; stops cleanly at the daily upload limit)
rclone copy "/Volumes/2 Tera Blac/Micro Learning" "gdrive:2021/MICRO LEARNING/_TO SORT" \
  --exclude-from excludes.txt --progress --transfers 4 \
  --drive-chunk-size 256M --drive-stop-on-upload-limit \
  --log-file micro-learning-copy.log --log-level INFO

# 3. Verify: both sizes must match, and check must end with 0 differences
rclone size "/Volumes/2 Tera Blac/Micro Learning" --exclude-from excludes.txt
rclone size "gdrive:2021/MICRO LEARNING/_TO SORT"
rclone check "/Volumes/2 Tera Blac/Micro Learning" "gdrive:2021/MICRO LEARNING/_TO SORT" \
  --exclude-from excludes.txt --one-way --combined micro-learning-check.txt
```

Repeat for `Megim` (`gdrive:2022/MEGIM/_TO SORT`) and `TRAILER QODRAT`
(`gdrive:2022/TRAILER QODRAT/_TO SORT`). Hold `Backup/Lingga` and the music
folders until their owners say where they belong. Start with the small
projects (`Megim`, `TRAILER QODRAT`) to prove the procedure before the
900 GB one.

## After verifying

- A second person opens at least five files from the copy, including the largest.
- Upload the `*-copy.log` and `*-check.txt` files to `00_INFO` in the shared
  drive as evidence, and add the project to the backup log there with the
  drive's asset number (LDR-HDD----0009), the date and the verifier.
- Do not wipe or reuse the drive yet.
