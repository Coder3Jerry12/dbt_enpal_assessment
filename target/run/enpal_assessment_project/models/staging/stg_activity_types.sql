
  create view "postgres"."public_pipedrive_analytics"."stg_activity_types__dbt_tmp"
    
    
  as (
    

select
    id as activity_type_id,
    trim(name) as activity_type_name,
    trim(type) as activity_type_code,
    -- Convert active to boolean
    case 
        when upper(active) = 'YES' then true
        when upper(active) = 'NO' then false
        else null
    end as is_active,
    
    -- Data quality flags
    case when id is null then true else false end as has_null_id,
    case when name is null or trim(name) = '' then true else false end as has_null_or_empty_name,
    case when type is null or trim(type) = '' then true else false end as has_null_or_empty_type
    
from "postgres"."public"."activity_types"
  );