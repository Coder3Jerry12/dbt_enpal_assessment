
  
    

  create  table "postgres"."public_pipedrive_analytics"."int_activity_summary__dbt_tmp"
  
  
    as
  
  (
    

-- Foundational model: All activities enriched with metadata and sequencing
-- Reusable for: activity counts, call analysis, engagement scoring

with activities_base as (
    select
        a.activity_id,
        a.deal_id,
        a.activity_type_code,
        a.activity_type_name,
        a.activity_category,
        a.assigned_to_user,
        a.is_completed,
        a.due_date,
        a.completed_date,
        at.activity_type_name as activity_type_full_name,
        at.is_active as activity_type_is_active,
        u.user_name as assigned_user_name,
        u.user_email as assigned_user_email
    from "postgres"."public_pipedrive_analytics"."stg_activities" a
    left join "postgres"."public_pipedrive_analytics"."stg_activity_types" at
        on a.activity_type_code = at.activity_type_code
    left join "postgres"."public_pipedrive_analytics"."stg_users" u
        on a.assigned_to_user = u.user_id
),

activities_enriched as (
    select
        *,
        -- Activity sequencing per deal by type
        row_number() over (
            partition by deal_id, activity_type_code 
            order by coalesce(completed_date, due_date)
        ) as activity_sequence_by_type,
        
        -- Overall activity sequence per deal
        row_number() over (
            partition by deal_id 
            order by coalesce(completed_date, due_date)
        ) as activity_sequence_overall,
        
        -- Time calculations
        case 
            when is_completed = false and due_date < current_timestamp 
            then true
            else false
        end as is_overdue,
        
        case 
            when due_date is not null 
            then (due_date::date - current_date)
            else null
        end as days_until_due,
        
        case 
            when completed_date is not null and due_date is not null
            then (completed_date::date - due_date::date)
            else null
        end as completion_delay_days,
        
        -- Activity status
        case 
            when is_completed = true then 'Completed'
            when is_completed = false and due_date < current_timestamp then 'Overdue'
            when due_date is not null and (due_date::date - current_date) <= 7 then 'Due Soon'
            when due_date is not null then 'Upcoming'
            else 'No Due Date'
        end as activity_status
        
    from activities_base
)

select * from activities_enriched
  );
  