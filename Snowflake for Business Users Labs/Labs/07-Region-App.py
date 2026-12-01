# Hands-on #07 · Summit region explorer (Streamlit in Snowflake)
# Snowflake for Business Users · Copyright © 2026 Innovation In Software Corporation.
# In Workspaces: + Add New » Streamlit app, then replace the code in streamlit_app.py
# with this file and select Run. Lab Guide, Exercise 7 has the deploy and share steps.
import streamlit as st
from snowflake.snowpark.functions import col, concat, count_distinct, lit, quarter, sum as sum_, year

session = st.connection("snowflake").session()

st.title("Summit Outfitters · Net revenue by region")

# Snowpark DataFrame: the work runs in Snowflake, not in the app
lines = session.table("SUMMIT.SALES.ORDER_LINES").with_column(
    "ORDER_QUARTER",
    concat(year(col("ORDER_DATE")).cast("string"), lit("-Q"), quarter(col("ORDER_DATE")).cast("string")),
)

# Complete quarters only (the data ends on 2026-10-31, so 2026-Q4 holds October only),
# oldest first, opening on the latest complete quarter.
quarters = [r["ORDER_QUARTER"] for r in lines.filter(col("ORDER_DATE") < lit("2026-10-01"))
            .select("ORDER_QUARTER").distinct().sort(col("ORDER_QUARTER")).collect()]
selected = st.selectbox("Quarter", quarters, index=len(quarters) - 1)

df = (
    lines.filter(col("ORDER_QUARTER") == selected)
    .group_by("REGION")
    .agg(
        (sum_("SALES_AMOUNT") - sum_("RETURN_AMOUNT")).alias("NET_REVENUE"),
        count_distinct("ORDER_ID").alias("ORDERS"),
    )
    .sort(col("NET_REVENUE").desc())
    .to_pandas()
)

st.metric("Total net revenue", f"${df['NET_REVENUE'].sum():,.0f}")
st.bar_chart(df, x="REGION", y="NET_REVENUE")
st.dataframe(df, hide_index=True)
st.caption("Net revenue = sales after discount minus returns (the same definition as SALES_SV).")
