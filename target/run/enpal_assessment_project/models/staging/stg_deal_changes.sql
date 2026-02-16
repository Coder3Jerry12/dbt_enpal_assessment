
  create view "postgres"."public_pipedrive_analytics"."stg_deal_changes__dbt_tmp"
    
    
  as (
    

with source as (
    select
        deal_id,
        change_time,
        changed_field_key,
        new_value
    from "postgres"."public"."deal_changes"
),

validated as (
    select
        deal_id,
        change_time,
        changed_field_key,
        new_value,
        
        -- Parse based on field type with validation
        case 
            when changed_field_key in ('stage_id', 'user_id', 'lost_reason')
                and new_value ~ '^[0-9]+$'  -- Numeric check
            then new_value::int
            else null
        end as new_value_int,
        
        -- Parse timestamp fields
        case 
            when changed_field_key = 'add_time'
                and new_value ~ '^\d{4}-\d{2}-\d{2}'  -- Date format check
            then new_value::timestamp
            else null
        end as new_value_timestamp,
        
        -- Data quality flags
        case when deal_id is null then true else false end as has_null_deal_id,
        case when change_time is null then true else false end as has_null_change_time,
        case when change_time > current_timestamp + interval '1 day' then true else false end as is_future_outlier,
        case when change_time < '2000-01-01'::timestamp then true else false end as is_historical_outlier,
        case 
            when changed_field_key not in ('add_time', 'user_id', 'stage_id', 'lost_reason', 'status', 'value', 'title') 
            then true
            else false
        end as has_unexpected_field_key
        
    from source
)

select * from validated
  );