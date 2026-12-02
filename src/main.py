import pandas as pd
import plotly.express as px
import streamlit as st
import insights
import charts as ch

st.set_page_config(page_title="UK Train Rides", layout="wide")
st.title("UK Train Rides Dashboard")

c1, c2, c3 = st.columns(3)
c1.metric("Total Sales", str(insights.total_sales()) + " £")
c2.metric("Cancelled Rides %", str(insights.cancelled_rides_percentage()) + " %")
c3.metric("Total Routes", insights.total_routes())

left, middle, right = st.columns(3)

with left:
    st.subheader("Journey Status Distribution")
    st.plotly_chart(ch.journey_status(), use_container_width=True)
    st.subheader("Top Reasons for Delay")
    st.plotly_chart(ch.delay_reasons(), use_container_width=True)
with middle:
    st.subheader("Top 10 Worst Routes (Delayed %)")
    st.plotly_chart(ch.worst_routes(), use_container_width=True)
    st.subheader("Peak Hours of Travel")
    st.plotly_chart(ch.peak_hours(), use_container_width=True)
with right:
    st.subheader("Refund Requests by Status")
    st.plotly_chart(ch.refund_requests_by_status(), use_container_width=True)
    st.subheader("Sales per Month")
    st.plotly_chart(ch.sales_per_month(), use_container_width=True)