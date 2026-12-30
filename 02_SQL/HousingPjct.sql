CREATE DATABASE housing_analytics;
USE housing_analytics;

CREATE TABLE Properties(
PropertyID VARCHAR(10) PRIMARY KEY,
Area VARCHAR(50),
PropertyType VARCHAR(50),
TenureType VARCHAR(50),
Bedrooms INT,
CurrentStatus VARCHAR(50),
WeeklyRent DECIMAL(10.2),
BuildYear int);

CREATE TABLE RentSnapshots(
SnapshotMonth DATE,
PropertyID VARCHAR(10),
Area VARCHAR(50),
ArrearsAmount DECIMAL(10,2),
RentDue DECIMAL(10,2),
PaymentReceived DECIMAL(10,2),
PRIMARY KEY (SnapshotMonth,PropertyID),
FOREIGN KEY (PropertyID)
REFERENCES Properties(PropertyID));

CREATE TABLE Repairs(
RepairID VARCHAR(10) PRIMARY KEY,
PropertyID VARCHAR(10),
Area VARCHAR(50),
ReportedDate DATE,
RepairCategory VARCHAR(50),
Priority VARCHAR(30),
RepairStatus VARCHAR(50),
SLA_Days INT,
DaysToCompleteOrOpen INT,
CompletedDate DATE,
IsOverdue VARCHAR(5),
RepairCost DECIMAL(10,2),

FOREIGN KEY(PropertyID)
REFERENCES Properties(PropertyID));

Select count(*) from Properties;
Select count(*) from RentSnapshots;
Select count(*) from Repairs;

SELECT COUNT(*) AS total_properties,
SUM(
CASE 
WHEN CurrentStatus = 'Void'
THEN 1 ELSE 0
END
) AS void_properties,
ROUND(
100.0*SUM(
CASE
WHEN CurrentStatus = 'Void'
THEN 1 ELSE 0
END)/COUNT(*),2)
AS void_rate_percentage
FROM Properties; 

SELECT p.PropertyID, p.Area,p.PropertyType,
r.RepairID,r.RepairCategory,r.Priority,r.RepairStatus
FROM Properties AS p
INNER JOIN Repairs as r
ON p.PropertyID=r.PropertyID;

WITH latest_month AS (
SELECT MAX(SnapshotMonth) AS latest_date 
FROM RentSnapshots)
SELECT PropertyID, ArrearsAmount,
CASE
	WHEN ArrearsAmount=0 THEN 'No Arrears'
    WHEN ArrearsAmount<250 THEN 'Low'
    WHEN ArrearsAmount<750 THEN 'Medium'
    ELSE 'High'
END AS ArrearsCategory
From RentSnapshots WHERE SnapshotMonth=(
SELECT latest_date FROM latest_month
);

WITH MonthlyArrears AS (SELECT SnapshotMonth, SUM(ArrearsAmount) AS TotalArrears
FROM RentSnapshots
GROUP BY SnapshotMonth)
SELECT SnapshotMonth, TotalArrears, 
LAG(TotalArrears) OVER (
ORDER BY SnapshotMonth)
AS PreviousMonthArrears
FROM MonthlyArrears;

CREATE OR REPLACE VIEW vw_monthly_arrears AS
SELECT SnapshotMonth, SUM(ArrearsAmount) AS TotalArrears 
FROM RentSnapshots
GROUP BY SnapshotMonth;


CREATE OR REPLACE VIEW vw_property_status AS
SELECT Area, CurrentStatus,
COUNT(DISTINCT PropertyID) AS PropertyCount
FROM Properties
GROUP BY Area, CurrentStatus;


CREATE OR REPLACE VIEW vw_repairs_performance AS
SELECT Area, Priority,RepairStatus,
COUNT(DISTINCT RepairID) AS RepairCount,
SUM(
	CASE WHEN IsOverdue='Yes'
    THEN 1 ELSE 0 END
    ) AS OverdueCount,
ROUND(AVG(
CASE WHEN RepairStatus='Completed'
THEN DaysToCompleteOrOpen END
),1)
 AS AverageCompletionDays
FROM Repairs
GROUP BY Area, Priority, RepairStatus;
    
    
SELECT * FROM vw_monthly_arrears;
Select * FROM vw_property_status;
SELECT * FROM vw_repairs_performance;
