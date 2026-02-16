-- FINAL REPORT: Monthly Sales Funnel

SELECT 
    month,
    kpi_name,
    funnel_step,
    deals_count
FROM public_pipedrive_analytics.rep_sales_funnel_monthly
ORDER BY month DESC, funnel_step;

-- Latest Month Funnel Snapshot

SELECT 
    funnel_step,
    deals_count,
    -- Calculate drop-off percentages
    ROUND(
        100.0 * deals_count / FIRST_VALUE(deals_count) 
        OVER (ORDER BY funnel_step),
        2
    ) as pct_of_lead_generation
FROM pipedrive_analytics.rep_sales_funnel_monthly
WHERE month = (SELECT MAX(month) FROM pipedrive_analytics.rep_sales_funnel_monthly)
ORDER BY funnel_step;

-- Funnel Trends: Month-over-Month
SELECT 
    funnel_step,
    month,
    deals_count,
    LAG(deals_count) OVER (PARTITION BY funnel_step ORDER BY month) as prev_month_count,
    deals_count - LAG(deals_count) OVER (PARTITION BY funnel_step ORDER BY month) as mom_change,
    ROUND(
        100.0 * (deals_count - LAG(deals_count) OVER (PARTITION BY funnel_step ORDER BY month)) 
        / NULLIF(LAG(deals_count) OVER (PARTITION BY funnel_step ORDER BY month), 0),
        1
    ) as mom_change_pct
FROM pipedrive_analytics.rep_sales_funnel_monthly
WHERE funnel_step IN ('Step 1: Lead Generation', 'Step 2: Qualified Lead', 'Step 6: Closing')
ORDER BY funnel_step, month DESC;