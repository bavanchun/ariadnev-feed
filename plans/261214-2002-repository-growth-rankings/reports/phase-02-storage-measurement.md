# Snapshot storage measurement

Measured on 2026-12-14 in a Testcontainers PostgreSQL run (`pgvector/pgvector:0.8.7-pg18`) on the real `AddRepositoriesSchema` migration. Rows were inserted one snapshot date at a time, as a daily sweep writes them, with UUID v7 keys and 50,000 rows in `repositories.repositories` behind the foreign key. The measurement code was temporary and is not committed.

## Results

One `star_snapshots` partition. Sizes are in bytes. `total` is `pg_total_relation_size`.

- 20 monthly partitions of 50,000 rows each (1,000,000 rows, 5,000 repositories over 10 days). Every partition measured the same: heap 4,227,072, indexes 4,907,008 (primary key 2,039,808 and unique `(repository_id, snapshot_date)` 2,867,200), total 9,166,848. That is 183 bytes a row, about 183 MB for the 1,000,000 rows.
- One further partition at the tracking cap (50,000 repositories on each of 30 days, 1,500,000 rows): heap 126,681,088, indexes 127,762,432 (primary key 60,850,176 and unique key 66,912,256), total 254,500,864. That is 170 bytes a row: 84 heap and 85 indexes.

The parent table holds no data. An empty partition takes 16,384 bytes, for its two empty indexes.

## Projection

- At the cap, 18.25 million rows a year take about 3.1 GB (2.9 GiB) at 170 bytes a row. This is inside the plan's estimate of 2.5 to 3.5 GB.
- Indexes are half of the total.
- After thinning to Mondays only, an older year keeps one row in seven, about 0.44 GB, if the remaining rows are as dense after the deletion. Deleting rows does not return the space by itself, so the thinning step needs a table rewrite or has to tolerate the free space.
- The figures exclude write-ahead log, backups and the other tables.
