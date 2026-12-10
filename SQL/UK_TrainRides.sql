USE UK_TrainRides 

CREATE TABLE staging_rides (
transaction_id      NVARCHAR(50) ,
date_of_purchase    NVARCHAR(20) ,
time_of_purchase    NVARCHAR(20) ,
purchase_type       NVARCHAR(20) ,
payment_method      NVARCHAR(30) ,
railcard            NVARCHAR(30) ,
ticket_class        NVARCHAR(30) ,
ticket_type         NVARCHAR(30) ,
price               INT ,
departure_station   NVARCHAR(60) ,
arrival_destintion  NVARCHAR(60) ,
date_of_journey     NVARCHAR(20) ,
departure_time      NVARCHAR(20) ,
arrival_time        NVARCHAR(20) ,
actual_arrival_time NVARCHAR(20) ,
journey_status      NVARCHAR(20) ,
reason_for_delay    NVARCHAR(40) ,
refund_request      NVARCHAR(10) ,
);

-- Test the data
INSERT INTO staging_rides

SELECT * 
FROM import_railwayM 

SELECT COUNT(*) FROM staging_rides

SELECT COUNT(DISTINCT transaction_id) 
FROM staging_rides

SELECT COUNT(*) 
FROM staging_rides
WHERE actual_arrival_time IS NULL OR actual_arrival_time = '' 

SELECT journey_status , COUNT(*)
FROM staging_rides
GROUP BY journey_status 

CREATE TABLE Dim_Purchase_Date (
Purchase_Date_ID    INT IDENTITY(1,1) PRIMARY KEY ,
Full_Date           DATE NOT NULL UNIQUE ,
[Day]               INT ,
[Month]             INT ,
[Year]              INT ,
[Quarter]           INT , 
);
-- DROP TABLE Dim_Purchase_Date

INSERT INTO Dim_Purchase_Date(Full_Date , [Day] , [Month] , [Year] , [Quarter])
SELECT DISTINCT PurchaseDate , DAY(PurchaseDate) , Month(PurchaseDate) , DATEPART(QUARTER , PurchaseDate), YEAR(PurchaseDate)
FROM(SELECT TRY_CONVERT(date , date_of_purchase , 101 ) AS PurchaseDate 
     FROM staging_rides )AS  PConvertDates 
ORDER BY PurchaseDate 

CREATE TABLE Dim_Journey_Date (
Journey_Date_ID INT IDENTITY(1,1) PRIMARY KEY ,
Full_Date       DATE NOT NULL UNIQUE,
[Day]           INT ,
[Month]         INT ,
[Year]          INT ,
[Quarter]       INT 
);

INSERT INTO Dim_Journey_Date(Full_Date , [Day] , [Month] , [Year] , [Quarter])
SELECT DISTINCT JourneyDate , DAY(JourneyDate) , Month(JourneyDate) , DATEPART(QUARTER , JourneyDate), YEAR(JourneyDate)
FROM(SELECT TRY_CONVERT(date , date_of_journey , 101 ) AS JourneyDate
     FROM staging_rides )AS  JConvertDates 
ORDER BY JourneyDate 

CREATE TABLE Dim_Purchase (
PurchaseID     INT IDENTITY(1,1) PRIMARY KEY ,
Purchase_Type  NVARCHAR(20) NOT NULL ,
Payment_Method NVARCHAR(30) NOT NULL ,
CONSTRAINT UQ_Dim_Purchase UNIQUE (Purchase_Type , Payment_Method)
);

INSERT INTO Dim_Purchase (Purchase_Type , Payment_Method )
SELECT DISTINCT purchase_type , payment_method
FROM staging_rides 
ORDER BY purchase_type , payment_method

-- Test
SELECT * FROM Dim_Purchase

CREATE TABLE Dim_Ticket (
Ticket_ID    INT IDENTITY(1,1) PRIMARY KEY ,
Railcard     NVARCHAR(30) NOT NULL ,
Ticket_Class NVARCHAR(30) NOT NULL ,
Ticket_Type  NVARCHAR(30) NOT NULL ,
CONSTRAINT UQ_Dim_Tickit UNIQUE (Railcard , Ticket_Class , Ticket_Type)
);
INSERT INTO Dim_Ticket (Railcard , Ticket_Class , Ticket_Type)
SELECT DISTINCT railcard , ticket_class , ticket_type 
FROM staging_rides
ORDER BY railcard , ticket_class , ticket_type
--Test
SELECT COUNT(*) FROM Dim_Ticket
SELECT DISTINCT Railcard FROM Dim_Ticket
SELECT DISTINCT Ticket_Class FROM Dim_Ticket
SELECT DISTINCT Ticket_Type FROM Dim_Ticket

 -- DROP TABLE Dim_Ticket

 CREATE TABLE Dim_Route (
 Route_ID            INT IDENTITY(1,1) PRIMARY KEY ,
 Departure_station   NVARCHAR(30) ,
 Arrival_Destination NVARCHAR(30) ,
 CONSTRAINT UQ_Dim_Route UNIQUE (Departure_station , Arrival_Destination)
 );
 INSERT INTO Dim_Route(Departure_station , Arrival_Destination)
 SELECT DISTINCT departure_station , arrival_destintion 
 FROM staging_rides
 ORDER BY departure_station , arrival_destintion

CREATE TABLE Dim_Journey(
Journey_ID           INT IDENTITY(1,1) PRIMARY KEY ,
Departure_Time       TIME NOT NULL ,
Arrival_Time         TIME NOT NULL ,
Actual_Arrival_Time  TIME ,
Journey_Status       NVARCHAR(20) NOT NULL ,
Reason_for_Delay     NVARCHAR(20) NOT NULL ,
);
INSERT INTO Dim_Journey (Departure_Time ,Arrival_Time,Actual_Arrival_Time, Journey_Status,Reason_for_Delay)
SELECT DISTINCT TRY_CONVERT(TIME , departure_time),
                TRY_CONVERT(TIME , arrival_time),
                TRY_CONVERT(TIME , NULLIF(actual_arrival_time , '')),
                journey_status , reason_for_delay
FROM staging_rides 

CREATE TABLE Fact_TrainRides (
Transaction_ID    NVARCHAR(50) NOT NULL PRIMARY KEY ,
Purchase_Date_ID  INT NOT NULL ,
Journey_Date_ID   INT NOT NULL ,
Purchase_ID       INT NOT NULL ,
Ticket_ID         INT NOT NULL ,
Route_ID          INT NOT NULL ,
Journey_ID        INT NOT NULL ,
Price             INT NOT NULL ,
Purchase_Time     TIME NULL ,
Refund_Request    TINYINT NOT NULL ,
CONSTRAINT FK_Fact_PurchaseDate FOREIGN KEY (Purchase_Date_ID) REFERENCES Dim_Purchase_Date(Purchase_Date_ID),
CONSTRAINT FK_Fact_JourneyDate FOREIGN KEY (Journey_Date_ID) REFERENCES Dim_Journey_Date(Journey_Date_ID),
CONSTRAINT FK_Fact_Purchase FOREIGN KEY (Purchase_ID) REFERENCES Dim_Purchase(PurchaseID),
CONSTRAINT FK_Fact_Ticket FOREIGN KEY (Ticket_ID) REFERENCES Dim_Ticket(Ticket_ID),
CONSTRAINT FK_Fact_Route FOREIGN KEY (Route_ID) REFERENCES Dim_Route(Route_ID),
CONSTRAINT FK_Fact_Journey FOREIGN KEY (Journey_ID) REFERENCES Dim_Journey(Journey_ID),
);
INSERT INTO Fact_TrainRides (Transaction_ID , Purchase_Date_ID ,Journey_Date_ID, Purchase_ID,
                              Ticket_ID ,Route_ID ,Journey_ID, Price,Purchase_Time, Refund_Request)
SELECT S.transaction_id , PD.Purchase_Date_ID , JD.Journey_Date_ID , P.PurchaseID , T.Ticket_ID , 
       R.Route_ID , J.Journey_ID , S.price , TRY_CONVERT(TIME , S.time_of_purchase),
       CASE WHEN S.refund_request = 'YES' THEN 1 ELSE 0 END 
FROM staging_rides S 
JOIN Dim_Purchase_Date PD ON PD.Full_Date = TRY_CONVERT(date , s.date_of_purchase,101)
JOIN Dim_Journey_Date  JD ON JD.Full_Date = TRY_CONVERT(date , s.date_of_journey ,101)
JOIN Dim_Purchase       P ON P.Purchase_Type = s.purchase_type AND P.Payment_Method = s.payment_method
JOIN Dim_Ticket         T ON T.Railcard = s.railcard AND T.Ticket_Class = S.ticket_class AND T.Ticket_Type = S.ticket_type
JOIN Dim_Route          R ON R.Departure_station = S.departure_station AND R.Arrival_Destination = S.arrival_destintion
JOIN Dim_Journey        J ON J.Departure_Time = TRY_CONVERT(TIME , S.departure_time) 
                         AND J.Arrival_Time = TRY_CONVERT(TIME , S.arrival_time) 
                         AND J.Journey_Status = S.journey_status 
                         AND J.Reason_for_Delay = S.reason_for_delay
                         AND (J.Actual_Arrival_Time = TRY_CONVERT(TIME , NULLIF(S.actual_arrival_time,''))
                         OR (J.Actual_Arrival_Time IS NULL AND NULLIF(S.actual_arrival_time , '') IS NULL)) 
-- =========================
-- Index :
-- =========================
CREATE NONCLUSTERED INDEX IX_Fact_PurcahaseDate ON Fact_TrainRides (Purchase_Date_ID)
CREATE NONCLUSTERED INDEX IX_Fact_JourneyDate   ON Fact_TrainRides (Journey_Date_ID)
CREATE NONCLUSTERED INDEX IX_Fact_Purcahase     ON Fact_TrainRides (Purchase_ID)
CREATE NONCLUSTERED INDEX IX_Fact_Ticket        ON Fact_TrainRides (Ticket_ID)
CREATE NONCLUSTERED INDEX IX_Fact_Route         ON Fact_TrainRides (Route_ID)
CREATE NONCLUSTERED INDEX IX_Fact_Journey       ON Fact_TrainRides (Journey_ID)

--=================================
-- Views :
--=================================
-- V1 : Flat View of the Whole Model
CREATE VIEW vw_TrainRides_Full AS
SELECT
    FT.Transaction_ID,
    pd.Full_Date  AS Purchase_Date,
    FT.Purchase_Time,
    jd.Full_Date  AS Journey_Date,
    DATENAME(WEEKDAY, jd.Full_Date) AS Journey_Weekday,
    p.Purchase_Type,
    p.Payment_Method,
    t.Railcard,
    t.Ticket_Class,
    t.Ticket_Type,
    r.Departure_Station,
    r.Arrival_Destination,
    j.Departure_Time,
    j.Arrival_Time,
    j.Actual_Arrival_Time,
    j.Journey_Status,
    j.Reason_for_Delay,
    FT.Price,
    FT.Refund_Request
FROM Fact_TrainRides FT
JOIN Dim_Purchase_Date pd ON pd.Purchase_Date_ID = FT.Purchase_Date_ID
JOIN Dim_Journey_Date  jd ON jd.Journey_Date_ID  = FT.Journey_Date_ID
JOIN Dim_Purchase      p  ON p.PurchaseID       = FT.Purchase_ID
JOIN Dim_Ticket        t  ON t.Ticket_ID         = FT.Ticket_ID
JOIN Dim_Route         r  ON r.Route_ID          = FT.Route_ID
JOIN Dim_Journey       j  ON j.Journey_ID        = FT.Journey_ID

-- V2 : Rides Full Details
CREATE VIEW VW_Rides_Full_Details AS 
SELECT FT.Transaction_ID , FT.Journey_Date_ID , R.Departure_station , R.Arrival_Destination , 
       T.Ticket_Class , T.Ticket_Type , P.Purchase_Type , J.Journey_Status , J.Reason_for_Delay,
       FT.Price , FT.Route_ID
FROM Fact_TrainRides FT 
JOIN Dim_Route R    ON FT.Route_ID = R.Route_ID
JOIN Dim_Ticket T   ON FT.Ticket_ID = T.Ticket_ID
JOIN Dim_Purchase P ON FT.Purchase_ID = P.PurchaseID
JOIN Dim_Journey  J  ON FT.Journey_ID = J.Journey_ID

-- V3 : Route Performance Summary
CREATE VIEW VW_Route_Performance AS 
SELECT R.Departure_station , R.Arrival_Destination , 
       COUNT(FT.Transaction_ID) AS[Total Journeys] , 
       SUM(CASE WHEN J.Journey_Status  = 'Delayed' THEN 1 ELSE 0 END) AS [Delayed_Journeys],
       SUM(CASE WHEN J.Journey_Status  = 'Canceled' THEN 1 ELSE 0 END ) AS [Canceled Journeys],
       SUM(CASE WHEN FT.Refund_Request = 1 THEN 1 ELSE 0 END) AS [Refund_Requests]
FROM Fact_TrainRides FT 
JOIN Dim_Route R   ON FT.Route_ID = R.Route_ID
JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
GROUP BY R.Departure_station , R.Arrival_Destination

DROP VIEW VW_Route_Performance

SELECT TOP 10 *
FROM VW_Route_Performance

-- V4 : Monthly Revenue
CREATE VIEW VW_Monthly_revenue AS
SELECT JD.[Year] , JD.[Month] , COUNT(*) AS [Total Rides] , SUM(FT.Price) AS [Total Revenue] ,
       CAST(AVG(FT.Price*1.0) AS DECIMAL(5,2)) AS [Avg Ticket Price]
FROM Fact_TrainRides FT JOIN Dim_Journey_Date JD ON FT.Journey_Date_ID = JD.Journey_Date_ID
GROUP BY JD.[Year] , JD.[Month] 

ALTER VIEW VW_Monthly_revenue AS
SELECT R.Departure_station ,JD.[Year] , JD.[Month] , COUNT(*) AS [Total Rides] , SUM(FT.Price) AS [Total Revenue] ,
       CAST(AVG(FT.Price*1.0) AS DECIMAL(5,2)) AS [Avg Ticket Price]
FROM Fact_TrainRides FT JOIN Dim_Journey_Date JD ON FT.Journey_Date_ID = JD.Journey_Date_ID
                        JOIN Dim_Route R ON FT.Route_ID = R.Route_ID
GROUP BY JD.[Year] , JD.[Month] , R.Departure_station

SELECT * 
FROM VW_Monthly_revenue
-- V5 : Peak Hours View
CREATE VIEW vw_Peak_Hours AS
SELECT DATENAME(WEEKDAY, jd.Full_Date)  AS [weekday name],
       DATEPART(WEEKDAY, jd.Full_Date)  AS [weekday number],
       DATEPART(HOUR, j.Departure_Time) AS [departure hour],
       COUNT(*)                         AS [total ride],
       SUM(FT.Price)                     AS [total revenue],
       CAST(SUM(CASE WHEN j.Journey_Status <> 'On Time' THEN 1 ELSE 0 END) * 100.0
            / COUNT(*) AS DECIMAL(5,2)) AS [disruption rate PCT]
FROM Fact_TrainRides FT
JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = FT.Journey_Date_ID
JOIN Dim_Journey      j  ON j.Journey_ID       = FT.Journey_ID
GROUP BY DATENAME(WEEKDAY, jd.Full_Date),
         DATEPART(WEEKDAY, jd.Full_Date),
         DATEPART(HOUR, j.Departure_Time)


-- V6 : Monthly KPIs View
CREATE VIEW vw_Monthly_KPIs AS
SELECT jd.[Year]  AS yr,
       jd.[Month] AS mo,
       COUNT(*)     AS total_rides,
       SUM(f.Price) AS total_revenue,
       CAST(AVG(f.Price * 1.0) AS DECIMAL(10,2)) AS avg_price,
       CAST(SUM(CASE WHEN j.Journey_Status = 'Delayed'   THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS delay_rate_pct,
       CAST(SUM(CASE WHEN j.Journey_Status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS cancel_rate_pct,
       CAST(SUM(f.Refund_Request) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS refund_rate_pct
FROM Fact_TrainRides F
JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = f.Journey_Date_ID
JOIN Dim_Journey      j  ON j.Journey_ID       = f.Journey_ID
GROUP BY jd.[Year], jd.[Month]


--===========================
-- Queries 
--===========================
--                            ---- REVENUE & TICKET ANALYSIS ----
-- Q1 : Revenue By Ticket Class
SELECT COUNT(*) AS [Total Rides] ,T.Ticket_Class , SUM(FT.Price) AS [Total Revenue] , CAST(AVG(FT.Price*1.0) AS DECIMAL(10,2)) AS [Average Price]
FROM Dim_Ticket T JOIN Fact_TrainRides FT ON T.Ticket_ID = FT.Ticket_ID
GROUP BY T.Ticket_Class
ORDER BY [Total Revenue] DESC 

-- Q2 : Revenue By Ticket Type
SELECT COUNT(*) AS [Number Of Journey] , T.Ticket_Type , SUM(FT.Price) AS [Total Revenue] , CAST(AVG(FT.Price*1.0) AS DECIMAL(10,2)) AS [Average Price]
FROM Fact_TrainRides FT JOIN Dim_Ticket T ON FT.Ticket_ID = T.Ticket_ID 
GROUP BY T.Ticket_Type
ORDER BY [Total Revenue] DESC 

-- Q3 :Ticket Price Tiers 
SELECT [Price Tier] , COUNT(*) AS [Total Rides] ,SUM(Price) AS [Total Revenue] ,
       AVG(Price) AS [Avg Price] ,
       CAST(SUM(Price)*100.0 / SUM(SUM(Price)) OVER() AS DECIMAL(5,2)) AS [Revenue PCT]
FROM(
     SELECT Price , 
            CASE
               WHEN Price >= 50 THEN 'Premium' 
               WHEN Price >= 15 THEN 'Standard'
               ELSE 'Budget'
            END AS [Price Tier]
     FROM Fact_TrainRides
) AS Tiered
GROUP BY [Price Tier]
ORDER BY [Total Revenue] DESC;

-- Q4 : Ticket Type Share Within Each Ticket Class 
SELECT T.Ticket_Class , T.Ticket_Type , COUNT(*) AS [Total Rides] ,
       SUM(FT.Price) AS [Total Revenue] ,
       CAST(SUM(FT.Price) * 100.0 / SUM(SUM(FT.Price)) OVER(PARTITION BY T.Ticket_Class) AS DECIMAL (5,2)) AS [PCT Of Class]
FROM Fact_TrainRides FT JOIN Dim_Ticket T ON FT.Ticket_ID = T.Ticket_ID
GROUP BY T.Ticket_Class , T.Ticket_Type
ORDER BY T.Ticket_Class , [Total Revenue] DESC

-- Q5 : Top 5 Revenue Days Using Full View 
SELECT TOP 5 Journey_Date , SUM(Price) AS [Total Revenue]
FROM vw_TrainRides_Full
GROUP BY Journey_Date
ORDER BY [Total Revenue] DESC 

--                            ---- ROUTES & STATIONS PERFORMANCE ----

-- Q6 : Top 10 Revenue-Generating Routes 
SELECT TOP 10 R.Departure_station , R.Arrival_Destination , COUNT(*) AS [Total Rides] ,
       SUM(FT.Price) AS [Total Revenue] , 
       CAST(SUM(FT.Price) *100.0 / SUM(SUM(FT.Price)) OVER() AS DECIMAL(5,2)) AS [Revenue PCT] 
FROM Fact_TrainRides FT JOIN Dim_Route R ON FT.Route_ID = R.Route_ID
GROUP BY R.Departure_station , R.Arrival_Destination
ORDER BY [Total Revenue] DESC

-- Q7: Departure Stations Ranked by Revenue 
SELECT RANK() OVER(ORDER BY SUM(FT.Price) DESC) AS [Revenue Rank],
       R.Departure_Station,
       COUNT(*) AS [Total Rides] , SUM (FT.Price) AS [Total Revenue] ,
       CAST(AVG(FT.Price*1.0) AS DECIMAL(10,2)) AS [Avg Price]
FROM Fact_TrainRides FT JOIN Dim_Route R ON FT.Route_ID = R.Route_ID 
GROUP BY R.Departure_Station
ORDER BY [Revenue Rank]


-- Q8 : Route Revenue Quartiles :
WITH Route_Revenue AS (
     SELECT R.Route_ID AS [Number of Routes] , R.Departure_station , R.Arrival_Destination ,
            COUNT(*) AS Rides , SUM(FT.Price) AS Revenue 
     FROM Fact_TrainRides FT JOIN Dim_Route R ON FT.Route_ID = R.Route_ID
     GROUP BY R.Route_ID , R.Departure_station , R.Arrival_Destination
),
Quartiled AS (
    SELECT * , NTILE(4) OVER (ORDER BY Revenue DESC) AS Revenue_Quartile 
    FROM Route_Revenue
)
SELECT Revenue_Quartile , COUNT(*) AS Routes , SUM(Rides) AS [total rides] , 
       SUM(Revenue) AS [Total Revenue] , CAST(SUM(Revenue) * 1.0 / SUM(Rides) AS DECIMAL(5,2)) AS [Avg Price]
FROM Quartiled
GROUP BY Revenue_Quartile 
ORDER BY Revenue_Quartile

-- Q9 : Most Common Ticket Type Per Route
SELECT Departure_station , Arrival_Destination , Ticket_Type , COUNT(*) AS Rides
FROM VW_Rides_Full_Details
GROUP BY Departure_station , Arrival_Destination , Ticket_Type

--                            ---- TIME & PEAK HOURS  ----

-- Q10 : Rides and Revenue by Day of Week 
SET DATEFIRST 7 ;
SELECT DATENAME(WEEKDAY , JD.Full_Date) AS [Week Day Name] ,
       COUNT(*) AS [Total Rides] ,
       SUM(FT.Price) AS [Total Revenue] ,
       CAST(AVG(FT.Price * 1.0) AS DECIMAL (10,2)) AS [Avg Price]
FROM Fact_TrainRides FT JOIN Dim_Journey_Date JD ON FT.Journey_Date_ID = JD.Journey_Date_ID 
GROUP BY DATENAME(WEEKDAY , JD.Full_Date) , DATEPART(WEEKDAY , JD.Full_Date)
ORDER BY DATEPART(WEEKDAY , JD.Full_Date)

-- Q11 : Top 5 Busiest Departure Hours 
SELECT TOP 5 DATEPART(HOUR , J.Departure_Time) AS [Departure Hour],
             COUNT(*)      AS [Total Rides] ,
             SUM(FT.Price) AS [Total Revenue]
FROM Fact_TrainRides FT JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
GROUP BY DATEPART(HOUR , J.Departure_Time)
ORDER BY [Total Rides] DESC

-- Q12 : Top 3 Departure Hour for Each Station 
WITH Hourly AS (
SELECT R.Departure_station , DATEPART(HOUR , J.Departure_Time) AS [Departure Hour] ,
       COUNT(*) AS [Total Rides] 
FROM Fact_TrainRides FT JOIN Dim_Route R   ON FT.Route_ID   = R.Route_ID 
                        JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
GROUP BY R.Departure_station , DATEPART(HOUR , J.Departure_Time)
),
Ranked AS (
SELECT Departure_station , [Departure Hour] , [Total Rides] , 
       ROW_NUMBER() OVER(PARTITION BY Departure_Station ORDER BY [Total Rides] DESC , [Departure Hour]) AS [Hour Rank]
FROM Hourly
)
SELECT Departure_station , [Hour Rank] , [Departure Hour] , [Total Rides]
FROM Ranked
WHERE [Hour Rank] <= 3 
ORDER BY Departure_station , [Hour Rank]

-- Q13 : Daily Rides and Revenue per Ticket Class
SELECT jd.Full_Date AS journey_date,
       t.Ticket_Class,
       COUNT(*)     AS total_rides,
       SUM(f.Price) AS total_revenue
FROM Fact_TrainRides f
JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = f.Journey_Date_ID
JOIN Dim_Ticket       t  ON t.Ticket_ID        = f.Ticket_ID
GROUP BY jd.Full_Date, t.Ticket_Class
ORDER BY jd.Full_Date, t.Ticket_Class

-- Q14 : Friday Peak Hours With Disruption 
SELECT * 
FROM vw_Peak_Hours
WHERE [weekday name] = 'Friday' AND [disruption rate PCT] > 15 
ORDER BY [total ride] DESC

--                            ---- PURCHASE & PAYMENT BEHAVIOUR  ----

-- Q15 : Online vs Station Purchase 
SELECT P.Purchase_Type , COUNT(*) AS [Total Rides] , SUM(FT.Price) AS [Total Revenue] ,
      CAST(AVG(FT.Price*1.0) AS DECIMAL(5,2))AS [Avg Revenue] , 
      CAST( COUNT(*)*100.0 / SUM(COUNT(*)) OVER() AS DECIMAL(10,2)) AS [Rides PCT],
      CAST( SUM(FT.Price*100.0) / SUM(SUM(FT.Price)) OVER() AS DECIMAL(5,2)) AS [Revenue PCT]
FROM Fact_TrainRides FT JOIN Dim_Purchase P ON FT.Purchase_ID = P.PurchaseID
GROUP BY P.Purchase_Type
ORDER BY [Total Rides] DESC 

-- Q16 : Most Used Payment Method per Purchase Type
WITH pay AS (
    SELECT p.Purchase_Type,
           p.Payment_Method,
           COUNT(*) AS rides,
           CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY p.Purchase_Type) AS DECIMAL(5,2)) AS [share PCT],
           ROW_NUMBER() OVER (PARTITION BY p.Purchase_Type ORDER BY COUNT(*) DESC) AS RN
    FROM Fact_TrainRides FT
    JOIN Dim_Purchase p ON p.PurchaseID = FT.Purchase_ID
    GROUP BY p.Purchase_Type, p.Payment_Method
)
SELECT Purchase_Type, Payment_Method, rides, [share PCT]
FROM pay
WHERE rn = 1

--                            ---- DISTRUPTION , DELAY & REFUNDS  ----

-- Q17 :  Journey Status Distrubution 
SELECT J.Journey_Status,
       COUNT(*)     AS total_rides,
       CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS DECIMAL(5,2))         AS rides_pct,
       SUM(FT.Price) AS total_revenue,
       CAST(SUM(FT.Price) * 100.0 / SUM(SUM(FT.Price)) OVER () AS DECIMAL(5,2)) AS revenue_pct,
       CAST(AVG(FT.Price * 1.0) AS DECIMAL(10,2))                              AS avg_price
FROM Fact_TrainRides FT JOIN Dim_Journey J ON j.Journey_ID = FT.Journey_ID
GROUP BY j.Journey_Status
ORDER BY total_rides DESC

-- Q18 : Top 10 Routes by Delay and Cancellation Rate
SELECT TOP 10
       r.Departure_Station,
       r.Arrival_Destination,
       COUNT(*) AS total_rides,
       SUM(CASE WHEN j.Journey_Status <> 'On Time' THEN 1 ELSE 0 END) AS disrupted_rides,
       CAST(SUM(CASE WHEN j.Journey_Status <> 'On Time' THEN 1 ELSE 0 END) * 100.0
            / COUNT(*) AS DECIMAL(5,2)) AS disruption_rate_pct
FROM Fact_TrainRides FT JOIN Dim_Route   r ON r.Route_ID   = FT.Route_ID
                        JOIN Dim_Journey j ON j.Journey_ID = FT.Journey_ID
GROUP BY r.Departure_Station, r.Arrival_Destination
HAVING COUNT(*) >= 100
ORDER BY disruption_rate_pct DESC

-- Q19 : Journey Status Summary Report
EXEC SP_Journey_Status

-- Q20 : Disruption Rate by Departure Hour
WITH hourly AS (
    SELECT DATEPART(HOUR, j.Departure_Time) AS [departure hour],
           COUNT(*) AS [total rides],
           SUM(CASE WHEN j.Journey_Status <> 'On Time' THEN 1 ELSE 0 END) AS [disrupted rides]
    FROM Fact_TrainRides f JOIN Dim_Journey j ON j.Journey_ID = f.Journey_ID
    GROUP BY DATEPART(HOUR, j.Departure_Time)
)
SELECT [departure hour],
       [total rides],
       [disrupted rides],
       CAST([disrupted rides] * 100.0 / [total rides] AS DECIMAL(5,2)) AS [disruption rate PCT],
       CASE WHEN [disrupted rides] * 100.0 / [total rides]
                 > (SELECT SUM([disrupted rides]) * 100.0 / SUM([total rides]) FROM hourly)
            THEN 'Above Average'
            ELSE 'Normal'
       END AS flag
FROM hourly
ORDER BY [departure hour]

-- Q21 : Refund Report By Status 
EXEC SP_Refund_by_Status

-- Q22 : Delay and Cancellation Reasons
SELECT j.Reason_for_Delay,
       SUM(CASE WHEN j.Journey_Status = 'Delayed'   THEN 1 ELSE 0 END) AS [delayed rides],
       SUM(CASE WHEN j.Journey_Status = 'Cancelled' THEN 1 ELSE 0 END) AS [cancelled rides],
       COUNT(*) AS [total disrupted],
       CAST(SUM(CASE WHEN j.Journey_Status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0
            / COUNT(*) AS DECIMAL(5,2)) AS [cancelled PCT],
       CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS [share of disruptions]
FROM Fact_TrainRides FT JOIN Dim_Journey j ON j.Journey_ID = FT.Journey_ID
WHERE j.Reason_for_Delay <> 'No Delay'
GROUP BY j.Reason_for_Delay
ORDER BY [total disrupted] DESC

-- Q23 : Refund Rate by Journey Status
SELECT j.Journey_Status,
       COUNT(*)              AS [total rides],
       SUM(FT.Refund_Request) AS [refund requests],
       CAST(SUM(FT.Refund_Request) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS [refund rate PCT],
       SUM(CASE WHEN FT.Refund_Request = 1 THEN FT.Price ELSE 0 END)     AS [refunded value]
FROM Fact_TrainRides FT JOIN Dim_Journey j ON j.Journey_ID = FT.Journey_ID
GROUP BY j.Journey_Status
ORDER BY [refund rate PCT] DESC

-- Q24 : Top 10 Routes by Lost Revenue
WITH route_loss AS (
    SELECT r.Departure_Station, r.Arrival_Destination, SUM(FT.Price) AS [total revenue],
           SUM(CASE WHEN j.Journey_Status = 'Cancelled' OR FT.Refund_Request = 1
                    THEN FT.Price ELSE 0 END) AS [lost revenue]
    FROM Fact_TrainRides FT
    JOIN Dim_Route   r ON r.Route_ID   = FT.Route_ID
    JOIN Dim_Journey j ON j.Journey_ID = FT.Journey_ID
    GROUP BY r.Departure_Station, r.Arrival_Destination
)
SELECT TOP 10
       RANK() OVER (ORDER BY [lost revenue] DESC) AS [loss rank], Departure_Station, Arrival_Destination,
       [lost revenue], [total revenue],
       CAST([lost revenue] * 100.0 / [total revenue] AS DECIMAL(5,2)) AS [lost PCT]
FROM route_loss
ORDER BY [lost revenue] DESC

-- Q25 : Worst Routes - Delay Rate Over 20% 
SELECT *
FROM VW_Route_Performance
WHERE [Total Journeys] > 100 AND Delayed_Journeys * 100.0 / [Total Journeys] > 20


--                            ---- BOKKING LEAD TIME & ADVANCED ANALYSIS  ----

-- Q26 : Booking Lead Time Groups
WITH leads AS (
    SELECT FT.Price,
           FT.Refund_Request,
           CASE WHEN DATEDIFF(DAY, pd.Full_Date, jd.Full_Date) = 0 THEN 'Same-day'
                WHEN DATEDIFF(DAY, pd.Full_Date, jd.Full_Date) <= 6 THEN 'Short-notice'
                ELSE 'Advance' END AS [lead group]
    FROM Fact_TrainRides FT
    JOIN Dim_Purchase_Date pd ON pd.Purchase_Date_ID = FT.Purchase_Date_ID
    JOIN Dim_Journey_Date  jd ON jd.Journey_Date_ID  = FT.Journey_Date_ID
)
SELECT [lead group],
       COUNT(*) AS [total rides],
       CAST(AVG(Price * 1.0) AS DECIMAL(10,2)) AS [Avg_price],
       CAST(SUM(Refund_Request) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS [refund rate PCT]
FROM leads
GROUP BY [lead group]
ORDER BY [total rides] DESC

-- Q27 : KPI For February Only 
EXEC usp_KPI_Summary @Month = 2

-- Q28 : Average Booking Lead Time by Ticket Type
SELECT t.Ticket_Type,
       COUNT(*) AS [total rides],
       CAST(AVG(DATEDIFF(DAY, pd.Full_Date, jd.Full_Date) * 1.0) AS DECIMAL(10,2)) AS [Avg lead days],
       MAX(DATEDIFF(DAY, pd.Full_Date, jd.Full_Date)) AS [max lead days]
FROM Fact_TrainRides FT
JOIN Dim_Ticket        t  ON t.Ticket_ID         = FT.Ticket_ID
JOIN Dim_Purchase_Date pd ON pd.Purchase_Date_ID = FT.Purchase_Date_ID
JOIN Dim_Journey_Date  jd ON jd.Journey_Date_ID  = FT.Journey_Date_ID
GROUP BY t.Ticket_Type
ORDER BY [Avg lead days] DESC

-- Q29 : Monthly Revenue with Month-over-Month Growth
WITH monthly AS (
    SELECT jd.[Year]  AS YR,
           jd.[Month] AS MO,
           SUM(FT.Price) AS revenue
    FROM Fact_TrainRides FT JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = FT.Journey_Date_ID
    GROUP BY jd.[Year], jd.[Month]
)
SELECT YR, MO, revenue,
       LAG(revenue) OVER (ORDER BY yr, mo) AS [prev month revenue],
       CAST((revenue - LAG(revenue) OVER (ORDER BY yr, mo)) * 100.0
            / LAG(revenue) OVER (ORDER BY yr, mo) AS DECIMAL(6,2)) AS [growth PCT]
FROM monthly
ORDER BY YR, MO

-- Q30 : Daily Revenue with Running Total per Month
SELECT jd.Full_Date,
       COUNT(*)     AS [total rides] ,
       SUM(FT.Price) AS [daily revenue],
       SUM(SUM(FT.Price)) OVER (PARTITION BY jd.[Year], jd.[Month]
                               ORDER BY jd.Full_Date) AS [month running total]
FROM Fact_TrainRides FT JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = FT.Journey_Date_ID
GROUP BY jd.Full_Date, jd.[Year], jd.[Month]
ORDER BY jd.Full_Date

-- Q31 : Best Month By Revenue
SELECT TOP 1 * 
FROM VW_Monthly_revenue
ORDER BY [Total Revenue] DESC 

-- Q32 : Months Where Cancel > Delay
SELECT *
FROM vw_Monthly_KPIs
WHERE cancel_rate_pct > delay_rate_pct 

--==================================
-- Stored Prosedure:
--==================================
-- Journey Status Samary :
CREATE PROCEDURE SP_Journey_Status AS
BEGIN 
    SELECT J.Journey_Status , COUNT(FT.Transaction_ID) AS [Total Journeys] , SUM(FT.Price) AS [Total Revenue]
    FROM Fact_TrainRides FT JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
    GROUP BY J.Journey_Status 
END

-- Refund Requests by Journey Status :
CREATE PROCEDURE SP_Refund_by_Status AS 
BEGIN 
    SELECT J.Journey_Status , COUNT(FT.Transaction_ID) AS [Refund Count] , SUM(FT.Price) AS [Refund Amount]
    FROM Fact_TrainRides FT JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
    WHERE FT.Refund_Request = 'Yes'
    GROUP BY J.Journey_Status
END 

ALTER PROCEDURE SP_Refund_by_Status AS 
BEGIN 
    SELECT J.Journey_Status , COUNT(FT.Transaction_ID) AS [Refund Count] , SUM(FT.Price) AS [Refund Amount]
    FROM Fact_TrainRides FT JOIN Dim_Journey J ON FT.Journey_ID = J.Journey_ID
    WHERE FT.Refund_Request = 1
    GROUP BY J.Journey_Status
END 

-- KPI Summary Procedure
CREATE PROCEDURE dbo.usp_KPI_Summary
    @Month INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT COUNT(*)     AS total_rides,
           SUM(f.Price) AS total_revenue,
           CAST(AVG(f.Price * 1.0) AS DECIMAL(10,2)) AS avg_price,
           CAST(SUM(CASE WHEN j.Journey_Status = 'Delayed'   THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS delay_rate_pct,
           CAST(SUM(CASE WHEN j.Journey_Status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS cancel_rate_pct,
           CAST(SUM(f.Refund_Request) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS refund_rate_pct
    FROM Fact_TrainRides f
    JOIN Dim_Journey_Date jd ON jd.Journey_Date_ID = f.Journey_Date_ID
    JOIN Dim_Journey      j  ON j.Journey_ID       = f.Journey_ID
    WHERE (@Month IS NULL OR jd.[Month] = @Month);
EN

--==================================
-- Trigger
--==================================
CREATE TABLE Audit_Price_Changes(
Audit_ID INT IDENTITY(1,1) PRIMARY KEY , 
Ride_ID  INT ,
Old_Price DECIMAL(10,2) , 
New_Price DECIMAL(10,2) ,
Action_Type NVARCHAR(20) , 
Changed_At DATETIME DEFAULT GETDATE() 
)
ALTER TABLE Audit_Price_Changes
ALTER COLUMN Ride_ID NVARCHAR(50)

CREATE TRIGGER TRG_Audit_Price 
ON Fact_TrainRides 
AFTER UPDATE , DELETE 
AS 
BEGIN 
   INSERT INTO Audit_Price_Changes(Ride_ID , Old_Price , New_Price , Action_Type)
   SELECT d.Transaction_ID , d.Price , i.Price , 'UPDATE' 
   FROM deleted d JOIN inserted i ON d.Transaction_ID = i.Transaction_ID
   WHERE d.Price <> i.Price 

   INSERT INTO Audit_Price_Changes (Ride_ID , Old_Price , New_Price , Action_Type)
   SELECT d.Transaction_ID, d.Price , Null , 'DELETE'
   FROM deleted d 
   WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.Transaction_ID = d.Transaction_ID)
END

UPDATE Fact_TrainRides
SET Price = 20 
WHERE Transaction_ID = '00004864-a97f-4926-a395'

UPDATE Fact_TrainRides
SET Price = 18
WHERE Transaction_ID = '00004864-a97f-4926-a395'

SELECT * FROM Audit_Price_Changes

SELECT TOP 1 Transaction_ID , Price
FROM Fact_TrainRides
