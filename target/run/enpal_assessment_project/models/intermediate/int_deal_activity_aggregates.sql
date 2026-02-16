
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_deal_activity_aggregates__dbt_tmp"
  
  
    as
  
  (
    

-- Foundational model: Aggregated activity metrics per deal
-- Reusable for: engagement scoring, activity volume analysis

with activities as (
    select * from "postgres"."public_pipedrive_analytics"."int_activity_summary"
),

activity_aggregates as (
    select
        deal_id,
        
        -- Overall counts
        count(*) as total_activities,
        count(*) filter (where is_completed = true) as completed_activities,
        count(*) filter (where is_completed = false) as pending_activities,
        count(*) filter (where is_overdue = true) as overdue_activities,
        
        -- By specific activity types (exact codes from your data)
        count(*) filter (where activity_type_code = 'meeting') as sales_call_1_count,
        count(*) filter (where activity_type_code = 'sc_2') as sales_call_2_count,
        count(*) filter (where activity_type_code = 'follow_up') as follow_up_count,
        count(*) filter (where activity_type_code = 'after_close_call') as after_close_count,
        
        -- By category
        count(*) filter (where activity_category = 'Call') as total_calls,
        count(*) filter (where activity_category = 'Follow-up') as total_followups,
        
        -- First occurrence dates (for funnel sub-steps)
        min(completed_date) filter (where activity_type_code = 'meeting') as first_sales_call_1_date,
        min(completed_date) filter (where activity_type_code = 'sc_2') as first_sales_call_2_date,
        min(completed_date) filter (where activity_type_code = 'follow_up') as first_follow_up_date,
        min(completed_date) filter (where activity_type_code = 'after_close_call') as first_after_close_date,
        
        -- General activity dates
        min(completed_date) as first_activity_date,
        max(completed_date) as last_activity_date,
        
        -- Completion metrics
        case 
            when count(*) > 0 
            then count(*) filter (where is_completed = true)::float / count(*)::float
            else 0
        end as activity_completion_rate,
        
        avg(completion_delay_days) filter (where is_completed = true) as avg_completion_delay_days,
        
        -- Activity velocity (activities per day)
        case 
            when max(completed_date) is not null 
                and min(completed_date) is not null
                and max(completed_date) > min(completed_date)
            then count(*) filter (where is_completed = true)::float / 
                 extract(day from (max(completed_date) - min(completed_date)))
            else null
        end as activities_per_day
        
    from activities
    group by deal_id
)

select
    *,
    -- Engagement score
    case 
        when total_activities = 0 then 0
        when completed_activities >= 5 and activity_completion_rate >= 0.8 then 5
        when completed_activities >= 3 and activity_completion_rate >= 0.7 then 4
        when completed_activities >= 2 then 3
        when completed_activities >= 1 then 2
        else 1
    end as activity_engagement_score
    
from activity_aggregates
  );
  