import plotly.express as px
import insights

COLORS = ["#BF4342", "#735751", "#A78A7F", "#E7D7C1"]

# Chart 1
def journey_status():
    return px.pie(
        values=insights.journey_status_counts().values,
        names=insights.journey_status_counts().index,
        color_discrete_sequence=COLORS,
    )

# Chart 2
def worst_routes():
    return px.bar(
        insights.worst_routes_crosstab(),
        x=insights.worst_routes_crosstab().values,
        y=insights.worst_routes_crosstab().index,
        color="Delayed", 
        labels={"x": "Number of Delayed Journeys", "y": "Routes"},
        color_continuous_scale=COLORS,
        orientation='h'
    ).update_layout(coloraxis_showscale=False)

# Chart 3
def delay_reasons():
    return px.bar(
        insights.delay_reasons_counts(),
        x=insights.delay_reasons_counts().values,
        y=insights.delay_reasons_counts().index,
        color=insights.delay_reasons_counts().index,
        color_discrete_sequence=COLORS,
        labels={"x": "Number of Delayed Journeys", "y": "Reasons for Delay"},
        orientation='h'
    ).update_layout(showlegend=False)

# Chart 4
def refund_requests_by_status():
    return px.bar(
        insights.refund_requests_by_status(),
        x=insights.refund_requests_by_status().index,
        y=insights.refund_requests_by_status().values,
        labels={"x": "Journey Status", "y": "Number of Refund Requests"},
        color_discrete_sequence=COLORS,
    )

# Chart 5
def peak_hours():
    return px.histogram(
        insights.peak_hours(),
        x=insights.peak_hours().index,
        y=insights.peak_hours().values,
        color=insights.peak_hours().index,
        labels={"x": "Hour of the Day", "y": "Number of Journeys"},
        color_discrete_sequence=COLORS,
    ).update_layout(showlegend=False)

# Chart 6
def sales_per_month():
    return px.line(
        insights.sales_per_month(),
        x=insights.sales_per_month().index.astype(str),
        y=insights.sales_per_month().values,
        labels={"x": "Month", "y": "Total Sales (£)"},
        color_discrete_sequence=COLORS,
    )