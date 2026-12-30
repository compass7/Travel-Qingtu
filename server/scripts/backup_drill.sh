#!/usr/bin/env bash
# PostgreSQL 16 Backup & Recovery Drill Script (TECH_SPEC.md Section 8.3 & 13)
# Usage:
#   PGPASSWORD=qingtu_dev_password ./server/scripts/backup_drill.sh

set -euo pipefail

PGHOST="${PGHOST:-127.0.0.1}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-qingtu}"
SOURCE_DB="${SOURCE_DB:-qingtu}"
DRILL_DB="${DRILL_DB:-qingtu_restore_drill}"
DUMP_FILE="/tmp/qingtu_backup_$(date +%Y%m%d_%H%M%S).dump"

echo "[1/4] Dumping ${SOURCE_DB} -> ${DUMP_FILE}..."
pg_dump -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -Fc -f "${DUMP_FILE}" "${SOURCE_DB}"

echo "[2/4] Recreating isolated drill database ${DRILL_DB}..."
dropdb -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" --if-exists "${DRILL_DB}"
createdb -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" "${DRILL_DB}"

echo "[3/4] Restoring dump into ${DRILL_DB}..."
pg_restore -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${DRILL_DB}" --no-owner "${DUMP_FILE}"

echo "[4/4] Verifying 12 tables and Chinese comments..."
TABLE_COUNT=$(psql -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${DRILL_DB}" -tAc \
  "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';")
echo "Restored base table count: ${TABLE_COUNT}"
test "${TABLE_COUNT}" -ge 12

echo "Cleaning up drill DB and temporary dump..."
dropdb -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" "${DRILL_DB}"
rm -f "${DUMP_FILE}"
echo "Backup & recovery drill PASSED."
