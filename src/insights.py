import pandas as pd

fact_train_rides = pd.read_csv("data/star/fact_train_rides.csv")
dim_route = pd.read_csv("data/star/dim_route.csv")
dim_ticket = pd.read_csv("data/star/dim_ticket.csv")
dim_purchase = pd.read_csv("data/star/dim_purchase.csv")
dim_journey = pd.read_csv("data/star/dim_journey.csv")
dim_purchase_date = pd.read_csv("data/star/dim_purchase_date.csv")
dim_journey_date = pd.read_csv("data/star/dim_journey_date.csv")

def stations():
    return pd.concat([dim_route["departure_station"], dim_route["arrival_station"]]).unique()

# 3 KPIS
def total_sales():
    return sum(fact_train_rides["price"])

def cancelled_rides_percentage():
    filter = dim_journey["journey_status"] == "Cancelled"
    return round(dim_journey[filter]["journey_status"].count() / len(dim_journey) * 100, 2)

def total_routes():
    return len(dim_route)

# Insight 1
def journey_status_counts():
    df = pd.merge(fact_train_rides, dim_journey, on="journey_id", how="left")
    return df["journey_status"].value_counts()

# Insight 2
def worst_routes_crosstab():
    df = pd.merge(fact_train_rides, dim_route, on="route_id", how="left").merge(dim_journey, on="journey_id", how="left")
    df["route"] = df["departure_station"] + " → " + df["arrival_station"]
    df = df.drop(columns=["departure_station", "arrival_station"])
    return pd.crosstab(df["route"], df["journey_status"], normalize="index").sort_values("Delayed", ascending=False).head(10)["Delayed"]

# Insight 3
def delay_reasons_counts():
    df = pd.merge(fact_train_rides, dim_journey, on="journey_id", how="left")
    filter = (df["reason_for_delay"] != "No Delay")
    return df[filter]["reason_for_delay"].value_counts()

# Insight 4
def refund_requests_by_status():
    df = pd.merge(fact_train_rides, dim_journey, on="journey_id", how="left")
    filter = (df["refund_request"] == True)
    refund_by_status = (
        df[filter]
        .groupby("journey_status")["refund_request"]
        .count()
        .reindex(df["journey_status"].unique(), fill_value=0)
    )
    return refund_by_status

# Insight 5
def peak_hours():
    df = pd.merge(fact_train_rides, dim_journey, on="journey_id", how="left")
    travel_by_hour = pd.to_datetime(df["departure_time"], format="%H:%M:%S").dt.hour.value_counts().sort_index()

    travel_by_hour.index = pd.to_datetime(
        travel_by_hour.index.astype(str),
        format="%H"
    ).strftime("%I %p").str.lstrip("0")
    return travel_by_hour

# Insight 6
def sales_per_month():
    df = fact_train_rides.merge(dim_purchase_date, on="purchase_date_id", how="left")
    df["purchase_date"] = pd.to_datetime(df["purchase_date"])
    sales_per_month = df.groupby(
        df["purchase_date"].dt.to_period("M")
    )["price"].sum()
    return sales_per_month