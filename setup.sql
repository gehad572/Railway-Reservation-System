-- ============================================================
-- Train Station Management System - Database Setup
-- Based on: train_station.sql (original schema)
-- Extended with columns & tables required by the web UI
-- Database: train_station_db
-- ============================================================

DROP DATABASE IF EXISTS train_station_db;
CREATE DATABASE train_station_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE train_station_db;

-- ============================================================
-- ORIGINAL TABLES FROM train_station.sql (extended for UI)
-- ============================================================

-- STATION — original: Station_id(VARCHAR), City, Station_name
-- Extended: INT auto-increment PK, bilingual names, contact info
CREATE TABLE IF NOT EXISTS Station (
    Station_ID INT AUTO_INCREMENT PRIMARY KEY,
    Name_EN VARCHAR(100) NOT NULL,
    Name_AR VARCHAR(100),
    Phone_Num VARCHAR(20),
    City_EN VARCHAR(50),
    City_AR VARCHAR(50),
    Street VARCHAR(100),
    Platform_Count INT DEFAULT 4
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- EMPLOYEE — original table was `worker`(Worker_id, shift, Name, Station_id)
-- Redesigned: full auth system with role-based access
CREATE TABLE IF NOT EXISTS Employee (
    Emp_ID INT AUTO_INCREMENT PRIMARY KEY,
    Phone VARCHAR(20),
    Email VARCHAR(100) UNIQUE,
    Password VARCHAR(255),
    Role VARCHAR(50),
    Name VARCHAR(100),
    National_ID VARCHAR(30),
    Age INT,
    Gender VARCHAR(10)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Employee Subclasses (new — needed for role-specific UI)
CREATE TABLE IF NOT EXISTS Driver (
    Emp_ID INT PRIMARY KEY,
    License VARCHAR(50),
    Employee_Name VARCHAR(100),
    Phone VARCHAR(20),
    FOREIGN KEY (Emp_ID) REFERENCES Employee(Emp_ID) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS Mechanic (
    Emp_ID INT PRIMARY KEY,
    Exp_Years INT,
    Specialty VARCHAR(100),
    FOREIGN KEY (Emp_ID) REFERENCES Employee(Emp_ID) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS Manager (
    Emp_ID INT PRIMARY KEY,
    Dept VARCHAR(50),
    FOREIGN KEY (Emp_ID) REFERENCES Employee(Emp_ID) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- TRAIN — original: Train_id(VARCHAR), Capacity, Type, train_num
-- Extended: added Model, Status columns
CREATE TABLE IF NOT EXISTS Train (
    Train_ID VARCHAR(20) PRIMARY KEY,
    Model VARCHAR(50),
    Capacity INT,
    Train_Num INT,
    Type VARCHAR(50),
    Status VARCHAR(20) DEFAULT 'Active'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ROUTE (new — original schema linked trips directly to stations)
CREATE TABLE IF NOT EXISTS Route (
    Route_ID INT AUTO_INCREMENT PRIMARY KEY,
    Distance FLOAT,
    Start_Station_ID INT,
    FOREIGN KEY (Start_Station_ID) REFERENCES Station(Station_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- TRIP — original: Trip_id(VARCHAR), Price, Arrival_t, Departure_t, Train_id, Station_id
-- Extended: INT PK, added Date, Route_ID, Emp_ID; Station linked via Route
CREATE TABLE IF NOT EXISTS Trip (
    Trip_ID INT AUTO_INCREMENT PRIMARY KEY,
    Date DATE,
    Dep_Time TIME,
    Arrival_Time TIME DEFAULT '00:00:00',
    Route_ID INT,
    Price DECIMAL(10,2) DEFAULT 0.00,
    Emp_ID INT DEFAULT NULL,
    Train_ID VARCHAR(20) DEFAULT NULL,
    FOREIGN KEY (Route_ID) REFERENCES Route(Route_ID),
    FOREIGN KEY (Emp_ID) REFERENCES Employee(Emp_ID),
    FOREIGN KEY (Train_ID) REFERENCES Train(Train_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- PASSENGER — original: ID, Mail, Phone, Name, National_id
-- Extended: split name, added auth fields (Username, Password, Gender)
CREATE TABLE IF NOT EXISTS Passenger (
    Passenger_ID INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50),
    Last_Name VARCHAR(50),
    Username VARCHAR(50) UNIQUE,
    Phone VARCHAR(20),
    Email VARCHAR(100) UNIQUE,
    Password VARCHAR(255),
    Gender VARCHAR(10),
    National_ID VARCHAR(14) UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- TICKET — original: Ticket_id, Date, Payment, Seat_num, passenger_id, trip_id
-- Restructured: Payment → separate table, passenger link → Purchases table
CREATE TABLE IF NOT EXISTS Ticket (
    Ticket_ID INT AUTO_INCREMENT PRIMARY KEY,
    Seat_Num INT,
    Trip_ID INT,
    FOREIGN KEY (Trip_ID) REFERENCES Trip(Trip_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- PAYMENT (new — extracted from original ticket.Payment column)
CREATE TABLE IF NOT EXISTS Payment (
    Payment_ID INT AUTO_INCREMENT PRIMARY KEY,
    Amount DECIMAL(10,2),
    Method VARCHAR(50),
    Timestamp DATETIME,
    Ticket_ID INT UNIQUE,
    FOREIGN KEY (Ticket_ID) REFERENCES Ticket(Ticket_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- MAINTENANCE (new — needed for mechanic dashboard UI)
CREATE TABLE IF NOT EXISTS Maintenance (
    Record_ID INT AUTO_INCREMENT PRIMARY KEY,
    Cost DECIMAL(10,2),
    Service_Type VARCHAR(50),
    Date DATE,
    Train_ID VARCHAR(20),
    FOREIGN KEY (Train_ID) REFERENCES Train(Train_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- SCHEDULE — original table kept as reference
-- (not actively used by UI pages; Trip table handles scheduling)
CREATE TABLE IF NOT EXISTS Schedule (
    Schedule_ID VARCHAR(50) PRIMARY KEY,
    Arrival TIME,
    Leaves TIME
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- RELATIONSHIP TABLES
-- ============================================================

-- Passenger ↔ Ticket (M:N) — replaces original ticket.passenger_id FK
CREATE TABLE IF NOT EXISTS Purchases (
    Passenger_ID INT,
    Ticket_ID INT,
    PRIMARY KEY (Passenger_ID, Ticket_ID),
    FOREIGN KEY (Passenger_ID) REFERENCES Passenger(Passenger_ID),
    FOREIGN KEY (Ticket_ID) REFERENCES Ticket(Ticket_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Route ↔ Station (M:N)
CREATE TABLE IF NOT EXISTS Follows (
    Route_ID INT,
    Station_ID INT,
    Stop_Order INT DEFAULT 1,
    PRIMARY KEY (Route_ID, Station_ID),
    FOREIGN KEY (Route_ID) REFERENCES Route(Route_ID),
    FOREIGN KEY (Station_ID) REFERENCES Station(Station_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Employee ↔ Train (M:N)
CREATE TABLE IF NOT EXISTS Drives (
    Emp_ID INT,
    Train_ID VARCHAR(20),
    PRIMARY KEY (Emp_ID, Train_ID),
    FOREIGN KEY (Emp_ID) REFERENCES Employee(Emp_ID),
    FOREIGN KEY (Train_ID) REFERENCES Train(Train_ID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- SAMPLE DATA — mapped from train_station.sql original data
-- ============================================================

-- Stations (mapped from original: ST-CAI→1, ST-ALX→2, ST-GIZ→3)
INSERT INTO Station (Name_EN, Name_AR, Phone_Num, City_EN, City_AR, Street, Platform_Count) VALUES
('Ramses Station', 'محطة رمسيس', '02-25753555', 'Cairo', 'القاهرة', 'Ramses Square', 12),
('Misr Station', 'محطة مصر', '03-4921007', 'Alexandria', 'الإسكندرية', 'Al-Mahatta Square', 8),
('Giza Station', 'محطة الجيزة', '02-35700843', 'Giza', 'الجيزة', 'Sudan Street', 6);

-- Trains (original data + added Model & Status columns)
INSERT INTO Train (Train_ID, Model, Capacity, Train_Num, Type, Status) VALUES
('TR-901', 'Talgo Express', 500, 901, 'Express', 'Active'),
('TR-110', 'ENR Local', 350, 110, 'Local', 'Active'),
('TR-200', 'Siemens Desiro', 450, 200, 'VIP', 'Active');

-- Employees (mapped from original worker table: W-001→1, W-002→2, W-003→3)
-- Password hash for 'password123'
INSERT INTO Employee (Phone, Email, Password, Role, Name, National_ID, Age, Gender) VALUES
('01012345001', 'mohamed.hassan@railway.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Driver', 'Mohamed Hassan', 'EMP-NID-001', 35, 'Male'),
('01012345002', 'ibrahim.khaled@railway.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Mechanic', 'Ibrahim Khaled', 'EMP-NID-002', 40, 'Male'),
('01012345003', 'fatma.saeed@railway.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Manager', 'Fatma Saeed', 'EMP-NID-003', 38, 'Female');

-- Driver subclass (mapped from W-001 Mohamed Hassan)
INSERT INTO Driver (Emp_ID, License, Employee_Name, Phone) VALUES
(1, 'DL-A-99001', 'Mohamed Hassan', '01012345001');

-- Mechanic subclass (mapped from W-002 Ibrahim Khaled)
INSERT INTO Mechanic (Emp_ID, Exp_Years, Specialty) VALUES
(2, 8, 'Engine Repair');

-- Manager subclass (mapped from W-003 Fatma Saeed)
INSERT INTO Manager (Emp_ID, Dept) VALUES
(3, 'Operations');

-- Drives relationships
INSERT INTO Drives (Emp_ID, Train_ID) VALUES
(1, 'TR-901'), (1, 'TR-110');

-- Routes (derived from original trip→station links)
-- Route 1: Cairo→Alexandria (original T101 departed from ST-CAI)
-- Route 2: Alexandria→Giza (original T102 departed from ST-ALX)
-- Route 3: Giza→Cairo (original T103 departed from ST-GIZ)
INSERT INTO Route (Distance, Start_Station_ID) VALUES
(220.5, 1),
(130.0, 2),
(45.0, 3);

-- Route-Station relationships (Follows)
INSERT INTO Follows (Route_ID, Station_ID, Stop_Order) VALUES
(1, 1, 1), (1, 2, 2),
(2, 2, 1), (2, 3, 2),
(3, 3, 1), (3, 1, 2);

-- Trips (mapped from original: T101→1, T102→2, T103→3)
-- Original Departure_t→Dep_Time, Arrival_t→Arrival_Time, Station_id→Route_ID
INSERT INTO Trip (Date, Dep_Time, Arrival_Time, Route_ID, Price, Emp_ID, Train_ID) VALUES
('2026-05-01', '08:30:00', '11:30:00', 1, 150.00, 1, 'TR-901'),
('2026-05-01', '12:00:00', '15:00:00', 2, 80.00, NULL, 'TR-110'),
('2026-05-02', '18:00:00', '21:00:00', 3, 250.00, NULL, 'TR-200');

-- Passengers (mapped from original: 1→1, 2→2, 3→3)
-- Original Name split into First_Name + Last_Name, Mail→Email, added auth fields
-- Password hash for 'password123'
INSERT INTO Passenger (First_Name, Last_Name, Username, Phone, Email, Password, Gender, National_ID) VALUES
('Ahmed', 'Ali', 'ahmed_ali', '0101234567', 'ahmed.ali@email.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Male', '29901011234567'),
('Sara', 'Mahmoud', 'sara_mah', '0119876543', 'sara.mah@email.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Female', '29905051234567'),
('Mona', 'Zaki', 'mona_zaki', '0125554433', 'mona.zaki@email.com', '$2y$10$8cUrI9sNGTQpP3u.kIvyyuVikgnLP8xVBvqpDhCHkZEjwdKMvDIt6', 'Female', '29908081234567');

-- Tickets (mapped from original: 501→1, 502→2, 503→3)
-- Original ticket had inline Payment & passenger_id; now separated
INSERT INTO Ticket (Seat_Num, Trip_ID) VALUES
(12, 1),
(25, 1),
(5, 2);

-- Purchases (maps original ticket.passenger_id relationship)
INSERT INTO Purchases VALUES (1, 1), (2, 2), (3, 3);

-- Payments (extracted from original ticket.Payment column)
-- Original: ticket 501=Cash, 502=Visa→Credit Card, 503=Wallet→Mobile Pay
INSERT INTO Payment (Amount, Method, Timestamp, Ticket_ID) VALUES
(150.00, 'Cash', '2026-05-01 08:30:00', 1),
(150.00, 'Credit Card', '2026-05-01 09:00:00', 2),
(80.00, 'Mobile Pay', '2026-05-02 12:00:00', 3);

-- Schedule (original table preserved as reference)
INSERT INTO Schedule (Schedule_ID, Arrival, Leaves) VALUES
('S101', '08:30:00', '08:45:00'),
('S102', '12:00:00', '12:15:00'),
('S103', '17:45:00', '18:00:00');

-- Maintenance sample records
INSERT INTO Maintenance (Cost, Service_Type, Date, Train_ID) VALUES
(2500.00, 'Wheel Turning', '2026-04-20', 'TR-901'),
(8000.00, 'Brake Replacement', '2026-04-18', 'TR-200'),
(1200.00, 'Pantograph Check', '2026-04-19', 'TR-110');
