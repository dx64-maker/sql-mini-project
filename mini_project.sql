#1
SELECT
    a.Name AS AirlineName,
    MAX(f.DepDelay) AS MaxDepDelayMinutes
FROM al_perf AS f
JOIN L_AIRLINE_ID AS a
    ON f.DOT_ID_Reporting_Airline = a.ID
WHERE f.Cancelled = 0
  AND f.DepDelay IS NOT NULL
GROUP BY a.Name
ORDER BY MaxDepDelayMinutes ASC;
#rows=18

#2
SELECT
    a.Name AS AirlineName,
    ABS(MIN(f.DepDelay)) AS MaxEarlyDepartureMinutes
FROM al_perf AS f
JOIN L_AIRLINE_ID AS a
    ON f.DOT_ID_Reporting_Airline = a.ID
WHERE f.Cancelled = 0
  AND f.DepDelay < 0
GROUP BY a.Name
ORDER BY MaxEarlyDepartureMinutes DESC;
#rows=18

#3
SELECT
    DayOfWeek,
    NumFlights,
    BusyRank
FROM (
    SELECT
        w.Day AS DayOfWeek,
        COUNT(*) AS NumFlights,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS BusyRank
    FROM al_perf AS f
    JOIN L_WEEKDAYS AS w
        ON f.DayOfWeek = w.Code
    GROUP BY w.Day
) AS t
ORDER BY BusyRank;
#rows=7

#4
SELECT
    ap.Name AS AirportName,
    f.Origin AS AirportCode,
    AVG(CASE WHEN f.DepDelay > 0 THEN f.DepDelay ELSE 0 END) AS AvgDepDelayMinutes
FROM al_perf AS f
JOIN L_AIRPORT AS ap
    ON f.Origin = ap.Code
WHERE f.Cancelled = 0
GROUP BY ap.Name, f.Origin
ORDER BY AvgDepDelayMinutes DESC
LIMIT 1;
#rows=1	

#Q5
SELECT
    l_air.Name AS Airline_Name,
    l_apt.Name AS Airport_Name,
    B.Avg_Delay
FROM (
    SELECT 
        DOT_ID_Reporting_Airline,
        Origin,
        AVG(DepDelay) AS Avg_Delay
    FROM al_perf
    WHERE Cancelled = 0
    GROUP BY DOT_ID_Reporting_Airline, Origin
) AS B
JOIN (
    SELECT 
        DOT_ID_Reporting_Airline,
        MAX(Avg_Delay) AS Max_Avg_Delay
    FROM (
        SELECT 
            DOT_ID_Reporting_Airline,
            Origin,
            AVG(DepDelay) AS Avg_Delay
        FROM al_perf
        WHERE Cancelled = 0
        GROUP BY DOT_ID_Reporting_Airline, Origin
    ) AS All_Avgs
    GROUP BY DOT_ID_Reporting_Airline
) AS A
    ON B.DOT_ID_Reporting_Airline = A.DOT_ID_Reporting_Airline 
   AND B.Avg_Delay = A.Max_Avg_Delay
JOIN L_AIRLINE_ID l_air 
    ON B.DOT_ID_Reporting_Airline = l_air.ID
JOIN L_AIRPORT l_apt 
    ON B.Origin = l_apt.Code;
#rows=18

#6a
SELECT
    COUNT(*) AS NumCancelledFlights
FROM al_perf
WHERE Cancelled = 1;
#rows=1

#6b
WITH cancels AS (
    SELECT
        f.Origin,
        f.CancellationCode,
        COUNT(*) AS NumCancel
    FROM al_perf AS f
    WHERE f.Cancelled = 1
    GROUP BY f.Origin, f.CancellationCode
),
ranked AS (
    SELECT
        c.*,
        ROW_NUMBER() OVER (
            PARTITION BY c.Origin
            ORDER BY c.NumCancel DESC
        ) AS rn
    FROM cancels AS c
)
SELECT
    ap.Name  AS AirportName,
    ap.Code  AS AirportCode,
    ca.Reason AS CancelReason,
    r.NumCancel
FROM ranked AS r
JOIN L_AIRPORT AS ap
    ON r.Origin = ap.Code
JOIN L_CANCELATION AS ca
    ON r.CancellationCode = ca.Code
WHERE r.rn = 1
ORDER BY r.NumCancel DESC;
#rows=306

#7
WITH daily_counts AS (
    SELECT
        f.FlightDate,
        COUNT(*) AS NumFlights
    FROM al_perf AS f
    GROUP BY f.FlightDate
)
SELECT
    FlightDate,
    NumFlights,
    AVG(NumFlights) OVER (
        ORDER BY FlightDate
        ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
    ) AS AvgFlightsPrev3Days
FROM daily_counts
ORDER BY FlightDate;
#rows=32