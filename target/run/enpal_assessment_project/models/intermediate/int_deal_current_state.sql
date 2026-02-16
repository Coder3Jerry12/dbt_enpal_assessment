
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_deal_current_state__dbt_tmp"
  
  
    as
  
  (
    

-- Foundational model: Current state of each deal
-- Reusable for: win/loss analysis, current pipeline, deal status

with deal_changes_parsed as (
    select
        deal_id,
        change_time,
        changed_field_key,
        new_value_int,
        new_value_timestamp
    from "postgres"."public_pipedrive_analytics"."stg_deal_changes"
),

latest_changes as (
    -- Get the latest value for each field per deal
    select
        deal_id,
        max(case when changed_field_key = 'stage_id' then change_time end) as latest_stage_change_time,
        max(case when changed_field_key = 'user_id' then change_time end) as latest_owner_change_time,
        max(case when changed_field_key = 'lost_reason' then change_time end) as lost_time,
        max(case when changed_field_key = 'add_time' then new_value_timestamp end) as deal_created_at
    from deal_changes_parsed
    group by deal_id
),

current_stage as (
    -- Current stage for each deal
    select
        dc.deal_id,
        dc.new_value_int as current_stage_id,
        s.stage_name as current_stage_name,
        dc.change_time as current_stage_changed_at
    from deal_changes_parsed dc
    inner join "postgres"."public_pipedrive_analytics"."stg_stages" s
        on dc.new_value_int = s.stage_id
    where dc.changed_field_key = 'stage_id'
        and dc.change_time = (
            select max(change_time)
            from deal_changes_parsed dc2
            where dc2.deal_id = dc.deal_id
                and dc2.changed_field_key = 'stage_id'
        )
),

current_owner as (
    -- Current owner for each deal
    select
        dc.deal_id,
        dc.new_value_int as current_owner_id,
        u.user_name as current_owner_name,
        u.user_email as current_owner_email,
        dc.change_time as current_owner_changed_at
    from deal_changes_parsed dc
    left join "postgres"."public_pipedrive_analytics"."stg_users" u
        on dc.new_value_int = u.user_id
    where dc.changed_field_key = 'user_id'
        and dc.change_time = (
            select max(change_time)
            from deal_changes_parsed dc2
            where dc2.deal_id = dc.deal_id
                and dc2.changed_field_key = 'user_id'
        )
),

lost_reason_data as (
    -- Lost deals with reasons
    select
        dc.deal_id,
        dc.new_value_int as lost_reason,
        dc.change_time as lost_at
    from deal_changes_parsed dc
    where dc.changed_field_key = 'lost_reason'
        and dc.new_value_int is not null
)

select
    lc.deal_id,
    lc.deal_created_at,
    cs.current_stage_id,
    cs.current_stage_name,
    cs.current_stage_changed_at,
    co.current_owner_id,
    co.current_owner_name,
    co.current_owner_email,
    co.current_owner_changed_at,
    lr.lost_reason,
    lr.lost_at,
    -- Classify deal status using stage names (not IDs)
    case 
        when lr.lost_reason is not null then 'Lost'
        when lower(cs.current_stage_name) like '%closing%' 
            or lower(cs.current_stage_name) like '%won%' then 'Won'
        else 'Open'
    end as deal_status,
    -- Days since creation
    current_date - lc.deal_created_at::date as days_since_created,
    -- Days in current stage
    current_date - cs.current_stage_changed_at::date as days_in_current_stage
from latest_changes lc
left join current_stage cs
    on lc.deal_id = cs.deal_id
left join current_owner co
    on lc.deal_id = co.deal_id
left join lost_reason_data lr
    on lc.deal_id = lr.deal_id
  );
  