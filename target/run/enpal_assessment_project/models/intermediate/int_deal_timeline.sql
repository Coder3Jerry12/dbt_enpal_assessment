
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_deal_timeline__dbt_tmp"
  
  
    as
  
  (
    

-- Foundational model: Complete timeline of all deal changes
-- Reusable for: velocity analysis, stage duration, conversion rates

with deal_changes_parsed as (
    select
        deal_id,
        change_time,
        changed_field_key,
        new_value,
        new_value_int,
        new_value_timestamp
    from "postgres"."public_pipedrive_analytics"."stg_deal_changes"
),

stage_changes_raw as (
    -- All stage transitions with stage names
    select
        dc.deal_id,
        dc.change_time,
        dc.new_value_int as stage_id,
        s.stage_name
    from deal_changes_parsed dc
    inner join "postgres"."public_pipedrive_analytics"."stg_stages" s
        on dc.new_value_int = s.stage_id
    where dc.changed_field_key = 'stage_id'
        and dc.new_value_int is not null
),

stage_changes as (
    -- Add previous stage info using window functions
    select
        deal_id,
        change_time,
        stage_id,
        stage_name,
        lag(change_time) over (
            partition by deal_id 
            order by change_time
        ) as previous_change_time,
        lag(stage_id) over (
            partition by deal_id 
            order by change_time
        ) as previous_stage_id,
        lag(stage_name) over (
            partition by deal_id 
            order by change_time
        ) as previous_stage_name
    from stage_changes_raw
),

deal_created as (
    -- When each deal was created
    select
        deal_id,
        min(new_value_timestamp) as deal_created_at
    from deal_changes_parsed
    where changed_field_key = 'add_time'
        and new_value_timestamp is not null
    group by deal_id
)

select
    sc.deal_id,
    sc.change_time,
    sc.stage_id,
    sc.stage_name,
    sc.previous_stage_id,
    sc.previous_stage_name,
    sc.previous_change_time,
    -- Calculate duration in previous stage
    case 
        when sc.previous_change_time is not null 
        then sc.change_time - sc.previous_change_time
        else null
    end as time_in_previous_stage,
    -- Time since deal creation
    sc.change_time - dc.deal_created_at as time_since_deal_created,
    -- Stage order for sorting
    sc.stage_id as stage_order,
    -- Flag for stage progression direction
    case
        when sc.previous_stage_id is not null 
            and sc.stage_id > sc.previous_stage_id then 'Forward'
        when sc.previous_stage_id is not null 
            and sc.stage_id < sc.previous_stage_id then 'Backward'
        when sc.previous_stage_id is null then 'Initial'
        else 'Lateral'
    end as stage_movement_direction,
    -- Flag significant stage changes (for conversion analysis)
    case
        when sc.previous_stage_id is not null 
            and sc.stage_id > sc.previous_stage_id then true
        else false
    end as is_progression
from stage_changes sc
left join deal_created dc
    on sc.deal_id = dc.deal_id
order by sc.deal_id, sc.change_time
  );
  