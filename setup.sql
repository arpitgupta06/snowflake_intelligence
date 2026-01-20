-- Role
create or replace role snowflake_intelligence_admin;
grant create warehouse on account to role snowflake_intelligence_admin;
grant create database on account to role snowflake_intelligence_admin;
grant create integration on account to role snowflake_intelligence_admin;

-- set role to current user
set current_user = (select current_user());
grant role snowflake_intelligence_admin to user identifier($current_user);
alter user set default_role = snowflake_intelligence_admin;
alter user set default_warehouse = DBT_HANDSON;

-- db & schema
use role snowflake_intelligence_admin;
create or replace database snowflake_intelligence_db;
create or replace schema retail;
use warehouse dbt_handson;

create or replace schema intelligence_agent;

-- create stage & file format
use schema retail;

create or replace file format csv_format
skip_header = 1
field_optionally_enclosed_by = '"'
type = 'csv';

create or replace stage marketing_data_stg
file_format = csv_format
url = 's3://sfquickstarts/sfguide_getting_started_with_snowflake_intelligence/'; 

-- tables
create or replace table marketing_campaign_metrics(
    date date,
    category varchar,
    campaign_name varchar,
    impression number,
    clicks number
);

copy into marketing_campaign_metrics from @marketing_data_stg/marketing;

create or replace table products(
    product_id number,
    product_name varchar,
    category varchar
);

copy into products from @marketing_data_stg/product;

create or replace table sales(
    date date,
    region varchar,
    product_id number,
    units_sold number,
    sales_amount number
);

copy into sales from @marketing_data_stg/sales;

create or replace table support_cases(
    id varchar,
    title varchar,
    product varchar,
    transcript varchar,
    date date
);

copy into support_cases from @marketing_data_stg/support;

create or replace table social_media(
    date date,
    category varchar,
    platform varchar,
    influencer varchar,
    mentions number
);

copy into social_media from @marketing_data_stg/social_media;

create or replace stage semantic_model encryption = (type = 'snowflake_sse') directory = (enable = true);

-- email integration
create or replace notification integration email_integration
    type = email
    enabled = true
    default_subject = 'snowflake_intelligence';

-- procedure
create or replace procedure send_email(
    recipient_email varchar,
    subject varchar,
    body varchar
)
returns varchar
language python
runtime_version = '3.12'
packages = ('snowflake-snowpark-python')
handler = 'send_email'
as
$$
def send_email(session, recipient_email, subject, body):
    try:
        escaped_body = body.replace("'", "''")

        session.sql(f"""
            call system$send_email(
                'email_integration',
                '{recipient_email}',
                '{subject}',
                '{escaped_body}',
                'text/html'
            )
        """).collect()

        return "Email sent successfully"
    except Exception as e:
        return f"Error sending email: {str(e)}"
$$;

alter account set cortex_enabled_cross_region = 'aws_us';