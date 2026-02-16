
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_deal_funnel_entries__dbt_tmp"
  
  
    as
  
  (
    

-- Foundational model: When deals entered each funnel step
-- Pure event log for funnel analysis

with stage_entries as (
    select
        deal_id,
        change_time as entry_time,
        date_trunc('month', change_time) as entry_month,
        date_trunc('week', change_time) as entry_week,
        date_trunc('day', change_time) as entry_date,
        stage_id,
        stage_name as funnel_step,
        'Stage' as entry_source,
        stage_id::numeric as sort_order  -- Cast to numeric to match activity sub-steps
    from "postgres"."public_pipedrive_analytics"."int_deal_timeline"
),

sales_call_1_entries as (
    -- First sales call (activity_type_code = 'meeting')
    select
        deal_id,
        first_sales_call_1_date as entry_time,
        date_trunc('month', first_sales_call_1_date) as entry_month,
        date_trunc('week', first_sales_call_1_date) as entry_week,
        date_trunc('day', first_sales_call_1_date) as entry_date,
        null::integer as stage_id,  -- Explicit cast to integer
        'Sales Call 1' as funnel_step,
        'Activity' as entry_source,
        2.1::numeric as sort_order  -- Explicit cast to numeric
    from "postgres"."public_pipedrive_analytics"."int_deal_activity_aggregates"
    where first_sales_call_1_date is not null
),

sales_call_2_entries as (
    -- Second sales call (activity_type_code = 'sc_2')
    select
        deal_id,
        first_sales_call_2_date as entry_time,
        date_trunc('month', first_sales_call_2_date) as entry_month,
        date_trunc('week', first_sales_call_2_date) as entry_week,
        date_trunc('day', first_sales_call_2_date) as entry_date,
        null::integer as stage_id,  -- Explicit cast to integer
        'Sales Call 2' as funnel_step,
        'Activity' as entry_source,
        3.1::numeric as sort_order  -- Explicit cast to numeric
    from "postgres"."public_pipedrive_analytics"."int_deal_activity_aggregates"
    where first_sales_call_2_date is not null
)

-- Combine all funnel entries
select * from stage_entries
union all
select * from sales_call_1_entries
union all
select * from sales_call_2_entries
  );
  