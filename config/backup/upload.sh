#!/bin/sh
# Uploads the newest database dump to S3, unencrypted, for the backup_offsite accessory.
# Every night into daily/, on Sundays also into weekly/, on the 1st also into monthly/; the bucket's
# lifecycle rules delete each prefix after its own time, and the IAM user may not delete anything.
# Pings uptime-kuma only when every upload worked, so a missing ping raises the alert.
set -eu

latest=$(ls -1 /data/dumps/*.dmp 2>/dev/null | sort | tail -1) # names start with the date
if [ -z "$latest" ]; then echo "no dump in /data/dumps" >&2; exit 1; fi
name=$(basename "$latest")

rclone copyto "$latest" "s3:$BUCKET/daily/$name"
if [ "$(date +%u)" = 7 ]; then rclone copyto "$latest" "s3:$BUCKET/weekly/$name"; fi
if [ "$(date +%d)" = 01 ]; then rclone copyto "$latest" "s3:$BUCKET/monthly/$name"; fi
echo "uploaded $name"

wget -q -O /dev/null "$KUMA_PUSH_URL"
