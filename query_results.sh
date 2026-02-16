#!/bin/bash
# Script to query rep_sales_funnel_monthly results

echo "=== Querying rep_sales_funnel_monthly ==="
echo ""

# Find the database container
CONTAINER=$(docker ps --format "{{.Names}}" | grep -i db | head -1)

if [ -z "$CONTAINER" ]; then
    echo "Error: No database container found"
    echo "Make sure Docker containers are running: docker-compose ps"
    exit 1
fi

echo "Using container: $CONTAINER"
echo ""

# Query the latest month's funnel
echo "=== Latest Month Funnel ==="
docker exec -it $CONTAINER psql -U admin -d postgres <<EOF
SELECT 
    month,
    kpi_name,
    funnel_step,
    deals_count
FROM public_pipedrive_analytics.rep_sales_funnel_monthly
WHERE month = (SELECT MAX(month) FROM public_pipedrive_analytics.rep_sales_funnel_monthly)
ORDER BY 
    CASE funnel_step
        WHEN 'Lead Generation' THEN 1
        WHEN 'Qualified Lead' THEN 2
        WHEN 'Sales Call 1' THEN 2.1
        WHEN 'Needs Assessment' THEN 3
        WHEN 'Sales Call 2' THEN 3.1
        WHEN 'Proposal/Quote Preparation' THEN 4
        WHEN 'Negotiation' THEN 5
        WHEN 'Closing' THEN 6
        WHEN 'Implementation/Onboarding' THEN 7
        WHEN 'Follow-up/Customer Success' THEN 8
        WHEN 'Renewal/Expansion' THEN 9
    END;
EOF

echo ""
echo "=== Monthly Summary ==="
docker exec -it $CONTAINER psql -U admin -d postgres <<EOF
SELECT 
    month,
    COUNT(*) as total_funnel_steps,
    SUM(deals_count) as total_deal_entries
FROM public_pipedrive_analytics.rep_sales_funnel_monthly
GROUP BY month
ORDER BY month DESC
LIMIT 10;
EOF

echo ""
echo "=== All Data (First 50 rows) ==="
docker exec -it $CONTAINER psql -U admin -d postgres <<EOF
SELECT 
    month,
    kpi_name,
    funnel_step,
    deals_count
FROM public_pipedrive_analytics.rep_sales_funnel_monthly
ORDER BY month DESC, 
         CASE funnel_step
             WHEN 'Lead Generation' THEN 1
             WHEN 'Qualified Lead' THEN 2
             WHEN 'Sales Call 1' THEN 2.1
             WHEN 'Needs Assessment' THEN 3
             WHEN 'Sales Call 2' THEN 3.1
             WHEN 'Proposal/Quote Preparation' THEN 4
             WHEN 'Negotiation' THEN 5
             WHEN 'Closing' THEN 6
             WHEN 'Implementation/Onboarding' THEN 7
             WHEN 'Follow-up/Customer Success' THEN 8
             WHEN 'Renewal/Expansion' THEN 9
         END
LIMIT 50;
EOF
