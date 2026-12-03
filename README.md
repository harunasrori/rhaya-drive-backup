# rhaya-drive-backup

Copies project folders from our physical hard drives to the shared Google Drive
and verifies the copy. Part of the Google Drive Backup SOP. Standalone: it does
not need the inventory web app.

Uses only `rclone copy` and `rclone check`. The source drive is only read;
nothing is synced, moved or deleted.

## Setup (once per Mac)

Needs macOS, [Homebrew](https://brew.sh), an agency Google account that is a
member of the shared drive, and the rclone OAuth Client ID and secret (ask the
admin; never commit them).

```bash
git clone https://github.com/datarhaya/rhaya-drive-backup.git
cd rhaya-drive-backup
./setup.command
```

`setup.command` installs rclone, asks for the Client ID and secret, opens the
browser to sign in, and lists the shared drive to prove the link works. Safe to
run again. The secret is stored only in `~/.config/rclone/rclone.conf`.

If macOS blocks a script, run `xattr -d com.apple.quarantine *.command` once.

## Back up a project

```bash
./backup-project.command
```

Pick the drive, the folder, the year and the project name. It measures the
folder, asks to confirm, copies to `<year>/<NAME>/_TO SORT` in the shared drive,
then verifies by checksum. Run it again to resume after an interruption or
Google's daily upload limit (about 750 GB/day). Keep the Mac plugged in; the
script keeps it awake with `caffeinate`.

Skip the questions:

```bash
SRC="/Volumes/MyDrive/Megim" YEAR=2022 NAME=MEGIM ./backup-project.command
DRY_RUN=1 SRC=... YEAR=... NAME=... ./backup-project.command   # show only
```

## After a copy

1. A second person opens 5+ files in Drive, including the largest.
2. The owner sorts `_TO SORT` into `01_ASSET`, `02_WORKING FILE`, `03_OUTPUT`.
3. Upload `logs/<name>-copy.log` and `logs/<name>-check.txt` to `00_INFO` in the
   shared drive and add a row to the backup log (drive asset number, date, verifier).
4. Do not wipe the source drive until the retention rule allows it.

## Files

- `setup.command`, `backup-project.command`: the two scripts.
- `excludes.txt`: rclone exclude list (hidden files, OS junk, Final Cut and
  Adobe caches, scanner files). Edit it to change what is skipped.
- `docs/pilot-ldr-hdd-0009.md`: the pilot runbook and figures for drive 0009.
