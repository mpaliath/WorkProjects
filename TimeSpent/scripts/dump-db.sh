#!/bin/bash
# Dump the Core Data SQLite contents from the sandboxed TestFlight/App Store app

DB="$HOME/Library/Containers/com.timespent.app/Data/Library/Application Support/TimeSpent/TimeSpent.sqlite"

if [ ! -f "$DB" ]; then
    echo "Database not found at: $DB"
    exit 1
fi

echo "=== Tasks ==="
sqlite3 -header -column "$DB" \
    "SELECT Z_PK, ZNAME, ZSTATE,
        datetime(ZSTARTEDAT + 978307200, 'unixepoch', 'localtime') as STARTED,
        datetime(ZENDEDAT + 978307200, 'unixepoch', 'localtime') as ENDED,
        round(ZACCUMULATEDTIME/3600.0, 2) as HOURS
    FROM ZTASKENTRY ORDER BY ZSTARTEDAT DESC;"

# Dump sessions if the table exists (new schema)
HAS_SESSIONS=$(sqlite3 "$DB" "SELECT count(*) FROM sqlite_master WHERE type='table' AND name='ZTIMESESSION';")
if [ "$HAS_SESSIONS" = "1" ]; then
    echo ""
    echo "=== Sessions ==="
    sqlite3 -header -column "$DB" \
        "SELECT S.Z_PK, T.ZNAME as TASK,
            datetime(S.ZSTARTEDAT + 978307200, 'unixepoch', 'localtime') as STARTED,
            datetime(S.ZENDEDAT + 978307200, 'unixepoch', 'localtime') as ENDED,
            round(S.ZDURATION/60.0, 1) as MINUTES
        FROM ZTIMESESSION S
        LEFT JOIN ZTASKENTRY T ON S.ZTASK = T.Z_PK
        ORDER BY S.ZSTARTEDAT DESC;"
fi
