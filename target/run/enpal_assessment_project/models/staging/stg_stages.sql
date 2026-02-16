
  create view "postgres"."public_pipedrive_analytics"."stg_stages__dbt_tmp"
    
    
  as (
    

with source as (
    select
        stage_id,
        trim(stage_name) as stage_name_raw
    from "postgres"."public"."stages"
),

standardized as (
    select
        stage_id,
        stage_name_raw,
        -- Standardize stage names (only "Qualified lead" needs fixing)
        case 
            when stage_id = 1 then 'Lead Generation'
            when stage_id = 2 then 'Qualified Lead'  -- Fix capitalization
            when stage_id = 3 then 'Needs Assessment'
            when stage_id = 4 then 'Proposal/Quote Preparation'
            when stage_id = 5 then 'Negotiation'
            when stage_id = 6 then 'Closing'
            when stage_id = 7 then 'Implementation/Onboarding'
            when stage_id = 8 then 'Follow-up/Customer Success'
            when stage_id = 9 then 'Renewal/Expansion'
            else stage_name_raw  -- Fallback for unexpected stages
        end as stage_name,
        
        -- Data quality flags
        case when stage_id is null then true else false end as has_null_stage_id,
        case when stage_name_raw is null or trim(stage_name_raw) = '' then true else false end as has_null_or_empty_stage_name,
        case when stage_id not between 1 and 9 then true else false end as is_unexpected_stage_id
        
    from source
)

select * from standardized
  );