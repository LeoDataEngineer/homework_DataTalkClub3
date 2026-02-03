-- 1. Create External Table: Data remains in GCS Bucket; only metadata is stored in BigQuery
CREATE OR REPLACE EXTERNAL TABLE `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata`
OPTIONS (
  format = 'parquet',
  uris = ['gs://dtc-de-course-484722-terra-bucket/yellow_tripdata_2024-*.parquet']
);

-- 2. Preview Data: View the first 10 rows from the external source
SELECT * FROM `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata` LIMIT 10;

-- 3. Create Native Table: Import and materialize data into BigQuery's managed storage
CREATE OR REPLACE TABLE `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned` AS
SELECT * FROM `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata`;

-- 4. Total Row Count (Native): Costs 0 bytes by reading directly from table metadata
SELECT COUNT(*) FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`;

-- 5. Distinct Count (External): Scans the specific column directly from Parquet files in GCS
SELECT COUNT(DISTINCT(PULocationID))
FROM `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata`;

-- 6. Distinct Count (Native): Scans the specific column from BigQuery's optimized storage
SELECT COUNT(DISTINCT(PULocationID))
FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`;

-- 7. Single Column Retrieval: Demonstrates columnar storage efficiency (only one column read)
SELECT PULocationID 
FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`;

-- 8. Multiple Column Retrieval: Scan cost increases as more columns are added to the query
SELECT PULocationID, DOLocationID 
FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`;

-- 9. Zero Fare Count: Filters records where the base fare amount is exactly zero
SELECT COUNT(*)
FROM `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata`
WHERE fare_amount = 0;

-- 10. Create Optimized Table: Uses Partitioning by date and Clustering by ID for performance
CREATE OR REPLACE TABLE `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_partitioned_clustered`
PARTITION BY DATE(tpep_dropoff_datetime)
CLUSTER BY VendorID AS
SELECT * FROM `dtc-de-course-484722.demo_dataset_terra.external_yellow_tripdata`;

-- 11. Query on Non-Partitioned Table: Performs a Full Table Scan (higher cost)
SELECT DISTINCT VendorID
FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`
WHERE tpep_dropoff_datetime BETWEEN '2024-03-01' AND '2024-03-15';

-- 12. Query on Partitioned Table: Prunes unnecessary partitions (lower cost/higher speed)
SELECT DISTINCT VendorID
FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_partitioned_clustered`
WHERE tpep_dropoff_datetime BETWEEN '2024-03-01' AND '2024-03-15';

-- 13. Final Verification: Fast metadata-based row count on the materialized table
SELECT COUNT(*) FROM `dtc-de-course-484722.demo_dataset_terra.yellow_tripdata_non_partitioned`;