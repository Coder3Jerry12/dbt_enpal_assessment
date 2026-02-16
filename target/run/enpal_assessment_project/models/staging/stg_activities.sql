
  create view "postgres"."public_pipedrive_analytics"."stg_activities__dbt_tmp"
    
    
  as (
    

with source as (
    select
        activity_id,
        type as activity_type_code,
        assigned_to_user,
        deal_id,
        done as is_completed,
        due_to as due_date,
        case 
            when done = true then due_to
            else null
        end as completed_date
    from "postgres"."public"."activity"
),

enriched as (
    select
        *,
        -- Map activity type codes to categories
        case
            when activity_type_code = 'meeting' then 'Call'  -- Sales Call 1
            when activity_type_code = 'sc_2' then 'Call'     -- Sales Call 2
            when activity_type_code = 'follow_up' then 'Follow-up'
            when activity_type_code = 'after_close_call' then 'Call'
            else 'Other'
        end as activity_category,
        
        -- Map to specific funnel sub-steps (for easier identification)
        case
            when activity_type_code = 'meeting' then 'Sales Call 1'
            when activity_type_code = 'sc_2' then 'Sales Call 2'
            when activity_type_code = 'follow_up' then 'Follow-up'
            when activity_type_code = 'after_close_call' then 'After Close Call'
            else activity_type_code
        end as activity_type_name,
        
        -- Data quality flags
        case when due_date is null then true else false end as has_null_due_date,
        case when due_date > current_timestamp + interval '1 year' then true else false end as is_future_outlier,
        case when deal_id is null then true else false end as has_null_deal_id,
        case when assigned_to_user is null then true else false end as has_null_user
        
    from source
)

select * from enriched
  );