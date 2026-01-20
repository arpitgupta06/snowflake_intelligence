-- use ai_agg to aggregate support cases summary and insert into a new table

use database snowflake_intelligence_db;
use schema retail;

create or replace table AGGREGATED_SUPPORT_CASES_SUMMARY as
 select 
    ai_agg(transcript,'Read and analyze all support cases to provide a long-form text summary in no less than 5000 words.') as summary
    from support_cases;

-- create cortext search service on table AGGREGATED_SUPPORT_CASES_SUMMARY
create or replace cortex search service aggregated_support_cases
on summary
attributes summary
warehouse = dbt_handson
embedding_model = 'snowflake-arctic-embed-m-v1.5'
target_lag = '1 hour'
initialize = on_schedule
as (
    select
        summary
    from AGGREGATED_SUPPORT_CASES_SUMMARY
);
