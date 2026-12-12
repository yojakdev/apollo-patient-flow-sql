USE apollo_patient_flow_demo;

-- 1. Hospital workload. Include hospitals without admissions.
SELECT h.hospital_name, COUNT(a.admission_id) AS admissions
FROM hospitals h
LEFT JOIN admissions a ON a.hospital_id = h.hospital_id
GROUP BY h.hospital_id, h.hospital_name
ORDER BY admissions DESC, h.hospital_name;

-- 2. Department wait times, readmissions, and bed occupancy.
-- Summarize each source before joining so the two granularities do not multiply.
WITH admissions_by_department AS (
    SELECT hospital_id, department_id, COUNT(*) AS admissions,
           AVG(wait_time_minutes) AS avg_wait_minutes,
           AVG(CASE WHEN discharge_date >= admission_date
                    THEN TIMESTAMPDIFF(MINUTE, admission_date, discharge_date) / 1440.0 END) AS avg_stay_days,
           100.0 * AVG(CASE WHEN readmission_flag IN (0, 1) THEN readmission_flag END) AS readmission_pct
    FROM admissions
    GROUP BY hospital_id, department_id
), beds_by_department AS (
    SELECT hospital_id, department_id, COUNT(*) AS occupancy_records,
           100.0 * SUM(occupied_beds) / NULLIF(SUM(available_beds), 0) AS occupancy_pct
    FROM bed_occupancy
    GROUP BY hospital_id, department_id
)
SELECT h.hospital_name, d.department_name, COALESCE(a.admissions, 0) AS admissions,
       ROUND(a.avg_wait_minutes, 1) AS avg_wait_minutes,
       ROUND(a.avg_stay_days, 2) AS avg_stay_days,
       ROUND(a.readmission_pct, 1) AS readmission_pct,
       COALESCE(b.occupancy_records, 0) AS occupancy_records,
       ROUND(b.occupancy_pct, 2) AS occupancy_pct,
       CASE WHEN b.occupancy_pct IS NULL THEN 'No occupancy data'
            WHEN b.occupancy_pct > 90 THEN 'Critical'
            WHEN b.occupancy_pct >= 85 THEN 'Watch'
            ELSE 'Below watch threshold' END AS occupancy_status
FROM departments d
JOIN hospitals h ON h.hospital_id = d.hospital_id
LEFT JOIN admissions_by_department a ON a.hospital_id = d.hospital_id AND a.department_id = d.department_id
LEFT JOIN beds_by_department b ON b.hospital_id = d.hospital_id AND b.department_id = d.department_id
ORDER BY a.avg_wait_minutes DESC, h.hospital_name, d.department_name;

-- 3. Emergency watchlist: strict >90% rule uses unrounded occupancy.
WITH emergency AS (
    SELECT h.hospital_name, d.department_name,
           SUM(b.occupied_beds) AS occupied_bed_days,
           SUM(b.available_beds) AS available_bed_days
    FROM bed_occupancy b
    JOIN departments d ON d.department_id = b.department_id AND d.hospital_id = b.hospital_id
    JOIN hospitals h ON h.hospital_id = b.hospital_id
    WHERE LOWER(d.department_name) LIKE '%emergency%'
    GROUP BY h.hospital_id, h.hospital_name, d.department_id, d.department_name
)
SELECT hospital_name, department_name,
       ROUND(100.0 * occupied_bed_days / NULLIF(available_bed_days, 0), 2) AS occupancy_pct,
       CASE WHEN available_bed_days = 0 THEN 'No occupancy data'
            WHEN 100.0 * occupied_bed_days > 90.0 * available_bed_days THEN 'Critical'
            ELSE 'Not critical' END AS occupancy_status
FROM emergency
ORDER BY 100.0 * occupied_bed_days / NULLIF(available_bed_days, 0) DESC;
