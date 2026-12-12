# Hospital Patient Flow & Bed Utilization | SQL Case Study

An independent WsCube Tech coursework project by Yojak Choubisa. The supplied dataset is fictional; it does not represent actual patients, clinicians, hospital operations, or an affiliation with Apollo Hospitals.

**Question:** Which departments should an operations team review first for long waits or high bed use?

## Findings on the fictional data

- **2,500 admissions** and **7,300 daily department occupancy records** across 4 hospitals and 20 departments.
- **106.7 minutes:** the highest average wait was for Emergency at the fictional Bangalore hospital, based on 116 admissions.
- **89.82%:** that department also had the highest weighted occupancy among the four Emergency departments. None crossed the exercise's strict **greater-than-90%** threshold.
- These are exercise results, not real hospital recommendations. Readmission percentages use the flag supplied in the coursework; the file does not define a clinical readmission window.

## Why the join matters

Admissions and daily occupancy have different row meanings. Joining them directly by department can repeat rows and inflate totals. The SQL summarizes each source by hospital and department first, then joins the summaries. Occupancy is total occupied bed-days divided by total available bed-days, not the average of daily percentages.

## Run with MySQL 8+

Run both files in the same MySQL connection. The import creates a new schema named `apollo_patient_flow_demo` and contains no table drops. Use a fresh schema for each clean import.

```bash
mysql -u YOUR_USER -p < coursework_data.sql
mysql -u YOUR_USER -p < analysis.sql
```

From MySQL Workbench, open and run `coursework_data.sql` first, then `analysis.sql`.

| File | What's in it |
|---|---|
| `coursework_data.sql` | Six tables, original fictional records, and indexes; isolated setup |
| `analysis.sql` | Hospital workload, department metrics, and Emergency occupancy watchlist |

Cross-checked the imported row counts, foreign keys, and query results with SQLite using an equivalent timestamp-difference function. A native MySQL execution was not performed in this workspace.
