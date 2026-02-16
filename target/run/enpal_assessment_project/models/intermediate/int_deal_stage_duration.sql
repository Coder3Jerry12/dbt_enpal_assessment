
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_deal_stage_duration__dbt_tmp"
  
  
    as
  
  (
    

-- How long deals spend in each stage
-- Reusable for: velocity analysis, bottleneck identification, stage health

with timeline as (
    select * from "postgres"."public_pipedrive_analytics"."int_deal_timeline"
),

stage_durations as (
    select
        deal_id,
        stage_id,
        stage_name,
        change_time as stage_entered_at,
        
        -- Next stage entry (or current time if still in stage)
        lead(change_time) over (
            partition by deal_id 
            order by change_time
        ) as stage_exited_at,
        
        -- Duration in stage
        coalesce(
            lead(change_time) over (
                partition by deal_id 
                order by change_time
            ),
            current_timestamp
        ) - change_time as duration_in_stage,
        
        -- Is this the current stage?
        case
            when lead(change_time) over (
                partition by deal_id 
                order by change_time
            ) is null then true
            else false
        end as is_current_stage
        
    from timeline
)

select
    deal_id,
    stage_id,
    stage_name,
    stage_entered_at,
    stage_exited_at,
    duration_in_stage,
    extract(day from duration_in_stage) as days_in_stage,
    extract(hour from duration_in_stage) as hours_in_stage,
    is_current_stage
from stage_durations
  );
  