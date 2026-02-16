
  
    

  create  table "postgres"."public_pipedrive_analytics"."rep_sales_funnel_monthly__dbt_tmp"
  
  
    as
  
  (
    

-- Monthly Sales Funnel Report
-- Shows how many deals entered each funnel step per month
-- Output columns: month | kpi_name | funnel_step | deals_count

with funnel_entries as (
    select
        entry_month::date as month,
        funnel_step,
        deal_id,
        sort_order
    from "postgres"."public_pipedrive_analytics"."int_deal_funnel_entries"
    where entry_time is not null
        and entry_month is not null
),

monthly_counts as (
    select
        month,
        funnel_step,
        sort_order,
        count(distinct deal_id) as deals_count
    from funnel_entries
    group by month, funnel_step, sort_order
),

-- Define all funnel steps with proper formatting
all_funnel_steps as (
    select 'Step 1: Lead Generation' as funnel_step, 1 as sort_order
    union all select 'Step 2: Qualified Lead', 2
    union all select 'Step 2.1: Sales Call 1', 2.1
    union all select 'Step 3: Needs Assessment', 3
    union all select 'Step 3.1: Sales Call 2', 3.1
    union all select 'Step 4: Proposal/Quote Preparation', 4
    union all select 'Step 5: Negotiation', 5
    union all select 'Step 6: Closing', 6
    union all select 'Step 7: Implementation/Onboarding', 7
    union all select 'Step 8: Follow-up/Customer Success', 8
    union all select 'Step 9: Renewal/Expansion', 9
),

all_months as (
    select distinct month
    from monthly_counts
),

complete_grid as (
    select
        am.month,
        afs.funnel_step,
        afs.sort_order
    from all_months am
    cross join all_funnel_steps afs
),

-- Map funnel_step from data to formatted names
monthly_counts_formatted as (
    select
        mc.month,
        case
            when mc.funnel_step = 'Lead Generation' then 'Step 1: Lead Generation'
            when mc.funnel_step = 'Qualified Lead' then 'Step 2: Qualified Lead'
            when mc.funnel_step = 'Sales Call 1' then 'Step 2.1: Sales Call 1'
            when mc.funnel_step = 'Needs Assessment' then 'Step 3: Needs Assessment'
            when mc.funnel_step = 'Sales Call 2' then 'Step 3.1: Sales Call 2'
            when mc.funnel_step = 'Proposal/Quote Preparation' then 'Step 4: Proposal/Quote Preparation'
            when mc.funnel_step = 'Negotiation' then 'Step 5: Negotiation'
            when mc.funnel_step = 'Closing' then 'Step 6: Closing'
            when mc.funnel_step = 'Implementation/Onboarding' then 'Step 7: Implementation/Onboarding'
            when mc.funnel_step = 'Follow-up/Customer Success' then 'Step 8: Follow-up/Customer Success'
            when mc.funnel_step = 'Renewal/Expansion' then 'Step 9: Renewal/Expansion'
            else mc.funnel_step
        end as funnel_step,
        mc.deals_count
    from monthly_counts mc
)

-- Final output with required schema
select
    cg.month,
    'Deals Entered' as kpi_name,
    cg.funnel_step,
    coalesce(mcf.deals_count, 0) as deals_count
from complete_grid cg
left join monthly_counts_formatted mcf
    on cg.month = mcf.month
    and cg.funnel_step = mcf.funnel_step
order by cg.month desc, cg.sort_order
  );
  