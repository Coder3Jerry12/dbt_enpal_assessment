
  create view "postgres"."public_pipedrive_analytics"."stg_users__dbt_tmp"
    
    
  as (
    

select
    id as user_id,
    trim(name) as user_name,
    lower(trim(email)) as user_email,  -- Normalize email to lowercase
    modified as user_modified,
    
    -- Data quality flags
    case when id is null then true else false end as has_null_user_id,
    case when name is null or trim(name) = '' then true else false end as has_null_or_empty_name,
    case 
        when email is null 
            or trim(email) = '' 
            or email not like '%@%.%'  -- Basic email validation
        then true 
        else false 
    end as has_invalid_email
    
from "postgres"."public"."users"
  );