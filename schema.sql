-- ============================================================================
-- Toll Plaza Record System (Domain: Transport and Travel)
-- MySQL Database Schema & Seed Data
-- Core Tables: toll_booths, vehicles, toll_transactions
-- ============================================================================

CREATE DATABASE IF NOT EXISTS toll_plaza_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE toll_plaza_db;

-- ----------------------------------------------------------------------------
-- 1. Core Table: Toll Booths
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS toll_booths (
    booth_id       INT AUTO_INCREMENT PRIMARY KEY,
    booth_code     VARCHAR(20)  NOT NULL UNIQUE,
    plaza_name     VARCHAR(100) NOT NULL,
    lane_number    INT          NOT NULL,
    direction      ENUM('NORTHBOUND', 'SOUTHBOUND', 'EASTBOUND', 'WESTBOUND') NOT NULL,
    booth_type     ENUM('FASTAG', 'CASH', 'HYBRID') NOT NULL DEFAULT 'HYBRID',
    operator_name  VARCHAR(100) NOT NULL,
    status         ENUM('ACTIVE', 'MAINTENANCE', 'CLOSED') NOT NULL DEFAULT 'ACTIVE',
    created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_lane_positive CHECK (lane_number > 0)
);

-- ----------------------------------------------------------------------------
-- 2. Core Table: Vehicles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS vehicles (
    vehicle_id      INT AUTO_INCREMENT PRIMARY KEY,
    registration_no VARCHAR(20)  NOT NULL UNIQUE,
    vehicle_type    ENUM('TWO_WHEELER', 'CAR_JEEP', 'LCV', 'BUS_TRUCK', 'HEAVY_MULTI_AXLE') NOT NULL,
    owner_name      VARCHAR(100) NOT NULL,
    contact_number  VARCHAR(20)  NOT NULL,
    fastag_id       VARCHAR(40)  NULL UNIQUE,
    registered_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------------------
-- 3. Core Table: Toll Transactions
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS toll_transactions (
    transaction_id   INT AUTO_INCREMENT PRIMARY KEY,
    receipt_number   VARCHAR(30)    NOT NULL UNIQUE,
    booth_id         INT            NOT NULL,
    vehicle_id       INT            NOT NULL,
    journey_type     ENUM('SINGLE', 'RETURN', 'MONTHLY_PASS') NOT NULL DEFAULT 'SINGLE',
    toll_amount      DECIMAL(10, 2) NOT NULL,
    payment_mode     ENUM('FASTAG', 'CASH', 'UPI', 'CARD') NOT NULL DEFAULT 'FASTAG',
    payment_status   ENUM('PAID', 'EXEMPTED', 'FAILED') NOT NULL DEFAULT 'PAID',
    transaction_time TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    remarks          VARCHAR(255)   NULL,
    CONSTRAINT chk_toll_non_negative CHECK (toll_amount >= 0),
    CONSTRAINT fk_txn_booth FOREIGN KEY (booth_id)
        REFERENCES toll_booths(booth_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_txn_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(vehicle_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- Useful indexes for reporting and lookups
CREATE INDEX idx_txn_time ON toll_transactions(transaction_time);
CREATE INDEX idx_txn_booth ON toll_transactions(booth_id);
CREATE INDEX idx_txn_vehicle ON toll_transactions(vehicle_id);

-- ----------------------------------------------------------------------------
-- Sample Seed Data (Idempotent)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO toll_booths (booth_code, plaza_name, lane_number, direction, booth_type, operator_name, status) VALUES
('TB-01', 'NH-48 Nelamangala Plaza', 1, 'NORTHBOUND', 'FASTAG', 'Ramesh Kumar', 'ACTIVE'),
('TB-02', 'NH-48 Nelamangala Plaza', 2, 'NORTHBOUND', 'HYBRID', 'Suresh Babu', 'ACTIVE'),
('TB-03', 'NH-48 Nelamangala Plaza', 3, 'SOUTHBOUND', 'FASTAG', 'Anita Sharma', 'ACTIVE'),
('TB-04', 'NH-48 Nelamangala Plaza', 4, 'SOUTHBOUND', 'CASH', 'Vikram Singh', 'MAINTENANCE');

INSERT IGNORE INTO vehicles (registration_no, vehicle_type, owner_name, contact_number, fastag_id) VALUES
('KA-01-AB-1234', 'CAR_JEEP', 'Arjun Mehta', '9845011223', 'FTG-10002341'),
('KA-05-MN-8899', 'BUS_TRUCK', 'Kaveri Travels', '9880044556', 'FTG-10007782'),
('MH-12-PQ-4567', 'LCV', 'Sahyadri Logistics', '9765022334', 'FTG-10009910'),
('TN-09-XY-3210', 'HEAVY_MULTI_AXLE', 'Deccan Freight Ltd', '9444055667', 'FTG-10005521'),
('KA-02-CD-7701', 'TWO_WHEELER', 'Priya Nair', '9900166778', NULL);

INSERT IGNORE INTO toll_transactions (receipt_number, booth_id, vehicle_id, journey_type, toll_amount, payment_mode, payment_status, remarks)
SELECT 'TXN-20261212-0001', b.booth_id, v.vehicle_id, 'SINGLE', 65.00, 'FASTAG', 'PAID', 'Auto FASTag deduction'
FROM toll_booths b, vehicles v
WHERE b.booth_code = 'TB-01' AND v.registration_no = 'KA-01-AB-1234';

INSERT IGNORE INTO toll_transactions (receipt_number, booth_id, vehicle_id, journey_type, toll_amount, payment_mode, payment_status, remarks)
SELECT 'TXN-20261212-0002', b.booth_id, v.vehicle_id, 'RETURN', 330.00, 'FASTAG', 'PAID', 'Commercial coach return pass'
FROM toll_booths b, vehicles v
WHERE b.booth_code = 'TB-03' AND v.registration_no = 'KA-05-MN-8899';

INSERT IGNORE INTO toll_transactions (receipt_number, booth_id, vehicle_id, journey_type, toll_amount, payment_mode, payment_status, remarks)
SELECT 'TXN-20261212-0003', b.booth_id, v.vehicle_id, 'SINGLE', 105.00, 'UPI', 'PAID', 'Paid at hybrid lane'
FROM toll_booths b, vehicles v
WHERE b.booth_code = 'TB-02' AND v.registration_no = 'MH-12-PQ-4567';

INSERT IGNORE INTO toll_transactions (receipt_number, booth_id, vehicle_id, journey_type, toll_amount, payment_mode, payment_status, remarks)
SELECT 'TXN-20261212-0004', b.booth_id, v.vehicle_id, 'SINGLE', 0.00, 'CASH', 'EXEMPTED', 'Two-wheeler exemption'
FROM toll_booths b, vehicles v
WHERE b.booth_code = 'TB-02' AND v.registration_no = 'KA-02-CD-7701';
