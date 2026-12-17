-- ============================================================
-- OmniStay: Global Hospitality & Multi-Property Hotel Chain
-- Management System
-- Converted and consolidated from the supplied DBMS project PDF.
-- Target DBMS: MySQL 8.0+
-- ============================================================

CREATE DATABASE IF NOT EXISTS OmniStay;
USE OmniStay;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS HOUSEKEEPING_LOG;
DROP TABLE IF EXISTS SERVICE_CHARGE;
DROP TABLE IF EXISTS FOLIO_BILLING;
DROP TABLE IF EXISTS RESERVATION_ROOM;
DROP TABLE IF EXISTS RESERVATION;
DROP TABLE IF EXISTS LOYALTY_ACCOUNT;
DROP TABLE IF EXISTS GUEST_PHONE;
DROP TABLE IF EXISTS EMPLOYEE;
DROP TABLE IF EXISTS ROOM;
DROP TABLE IF EXISTS GUEST;
DROP TABLE IF EXISTS ROOM_TYPE;
DROP TABLE IF EXISTS HOTEL_BRANCH;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. HOTEL_BRANCH
CREATE TABLE HOTEL_BRANCH (
    BranchID VARCHAR(10) NOT NULL,
    BranchName VARCHAR(100) NOT NULL,
    City VARCHAR(100) NOT NULL,
    Country VARCHAR(100) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Rating DECIMAL(2,1),
    CONSTRAINT pk_branch PRIMARY KEY (BranchID),
    CONSTRAINT uq_branch_name UNIQUE (BranchName),
    CONSTRAINT chk_rating CHECK (Rating BETWEEN 1.0 AND 5.0)
) ENGINE=InnoDB;

-- 2. ROOM_TYPE
CREATE TABLE ROOM_TYPE (
    TypeID VARCHAR(10) NOT NULL,
    TypeName VARCHAR(50) NOT NULL,
    BasePricePerNight DECIMAL(10,2) NOT NULL,
    Capacity INT NOT NULL,
    Description VARCHAR(255),
    CONSTRAINT pk_roomtype PRIMARY KEY (TypeID),
    CONSTRAINT uq_typename UNIQUE (TypeName),
    CONSTRAINT chk_price CHECK (BasePricePerNight > 0),
    CONSTRAINT chk_capacity CHECK (Capacity > 0)
) ENGINE=InnoDB;

-- 3. ROOM
CREATE TABLE ROOM (
    RoomID VARCHAR(10) NOT NULL,
    BranchID VARCHAR(10) NOT NULL,
    TypeID VARCHAR(10) NOT NULL,
    RoomNumber VARCHAR(10) NOT NULL,
    Floor INT NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Available',
    CONSTRAINT pk_room PRIMARY KEY (RoomID),
    CONSTRAINT uq_branch_room_number UNIQUE (BranchID, RoomNumber),
    CONSTRAINT fk_room_branch FOREIGN KEY (BranchID)
        REFERENCES HOTEL_BRANCH(BranchID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_room_type FOREIGN KEY (TypeID)
        REFERENCES ROOM_TYPE(TypeID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_room_status CHECK
        (Status IN ('Available', 'Occupied', 'Maintenance', 'Cleaning'))
) ENGINE=InnoDB;

-- 4. GUEST
CREATE TABLE GUEST (
    GuestID VARCHAR(10) NOT NULL,
    FirstName VARCHAR(60) NOT NULL,
    LastName VARCHAR(60) NOT NULL,
    Email VARCHAR(150) NOT NULL,
    Street VARCHAR(150),
    City VARCHAR(100),
    State VARCHAR(100),
    ZipCode VARCHAR(15),
    CONSTRAINT pk_guest PRIMARY KEY (GuestID),
    CONSTRAINT uq_guest_email UNIQUE (Email)
) ENGINE=InnoDB;

-- 5. GUEST_PHONE (multivalued Guest.Phone attribute)
CREATE TABLE GUEST_PHONE (
    GuestID VARCHAR(10) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    CONSTRAINT pk_guest_phone PRIMARY KEY (GuestID, Phone),
    CONSTRAINT fk_phone_guest FOREIGN KEY (GuestID)
        REFERENCES GUEST(GuestID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 6. LOYALTY_ACCOUNT (one optional account per guest)
CREATE TABLE LOYALTY_ACCOUNT (
    LoyaltyID VARCHAR(15) NOT NULL,
    GuestID VARCHAR(10) NOT NULL,
    TierLevel VARCHAR(20) NOT NULL DEFAULT 'Silver',
    TotalPoints INT NOT NULL DEFAULT 0,
    EnrolledDate DATE NOT NULL,
    CONSTRAINT pk_loyalty PRIMARY KEY (LoyaltyID),
    CONSTRAINT uq_loyalty_guest UNIQUE (GuestID),
    CONSTRAINT fk_loyalty_guest FOREIGN KEY (GuestID)
        REFERENCES GUEST(GuestID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_loyalty_tier CHECK
        (TierLevel IN ('Silver', 'Gold', 'Platinum', 'Diamond')),
    CONSTRAINT chk_loyalty_points CHECK (TotalPoints >= 0)
) ENGINE=InnoDB;

-- 7. EMPLOYEE
CREATE TABLE EMPLOYEE (
    EmployeeID VARCHAR(10) NOT NULL,
    BranchID VARCHAR(10) NOT NULL,
    FirstName VARCHAR(60) NOT NULL,
    LastName VARCHAR(60) NOT NULL,
    Role VARCHAR(60) NOT NULL,
    Salary DECIMAL(12,2) NOT NULL,
    HireDate DATE NOT NULL,
    CONSTRAINT pk_employee PRIMARY KEY (EmployeeID),
    CONSTRAINT fk_employee_branch FOREIGN KEY (BranchID)
        REFERENCES HOTEL_BRANCH(BranchID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_employee_salary CHECK (Salary > 0)
) ENGINE=InnoDB;

-- 8. RESERVATION
CREATE TABLE RESERVATION (
    ReservationID VARCHAR(15) NOT NULL,
    GuestID VARCHAR(10) NOT NULL,
    BookingDate DATE NOT NULL,
    CheckInDate DATE NOT NULL,
    CheckOutDate DATE NOT NULL,
    TotalAmount DECIMAL(12,2) NOT NULL DEFAULT 0,
    Status VARCHAR(20) NOT NULL DEFAULT 'Confirmed',
    CONSTRAINT pk_reservation PRIMARY KEY (ReservationID),
    CONSTRAINT fk_res_guest FOREIGN KEY (GuestID)
        REFERENCES GUEST(GuestID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_dates CHECK (CheckOutDate > CheckInDate),
    CONSTRAINT chk_res_amt CHECK (TotalAmount >= 0),
    CONSTRAINT chk_res_status CHECK
        (Status IN ('Confirmed', 'Checked-In', 'Checked-Out', 'Cancelled'))
) ENGINE=InnoDB;

-- 9. RESERVATION_ROOM (M:N junction / Allots relationship)
CREATE TABLE RESERVATION_ROOM (
    ReservationID VARCHAR(15) NOT NULL,
    RoomID VARCHAR(10) NOT NULL,
    AllocatedRate DECIMAL(10,2) NOT NULL,
    Nights INT NOT NULL,
    CONSTRAINT pk_reservation_room PRIMARY KEY (ReservationID, RoomID),
    CONSTRAINT fk_rr_reservation FOREIGN KEY (ReservationID)
        REFERENCES RESERVATION(ReservationID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_rr_room FOREIGN KEY (RoomID)
        REFERENCES ROOM(RoomID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_allocated_rate CHECK (AllocatedRate > 0),
    CONSTRAINT chk_rr_nights CHECK (Nights > 0)
) ENGINE=InnoDB;

-- 10. FOLIO_BILLING (one folio per reservation)
CREATE TABLE FOLIO_BILLING (
    FolioID VARCHAR(15) NOT NULL,
    ReservationID VARCHAR(15) NOT NULL,
    IssueDate DATE NOT NULL,
    TotalTax DECIMAL(10,2) NOT NULL DEFAULT 0,
    PaymentStatus VARCHAR(20) NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_folio PRIMARY KEY (FolioID),
    CONSTRAINT uq_folio_reservation UNIQUE (ReservationID),
    CONSTRAINT fk_folio_reservation FOREIGN KEY (ReservationID)
        REFERENCES RESERVATION(ReservationID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_folio_tax CHECK (TotalTax >= 0),
    CONSTRAINT chk_payment_status CHECK
        (PaymentStatus IN ('Pending', 'Paid', 'Refunded'))
) ENGINE=InnoDB;

-- 11. SERVICE_CHARGE
CREATE TABLE SERVICE_CHARGE (
    ChargeID VARCHAR(15) NOT NULL,
    FolioID VARCHAR(15) NOT NULL,
    ChargeDate DATE NOT NULL,
    ServiceType VARCHAR(50) NOT NULL,
    Amount DECIMAL(10,2) NOT NULL,
    Description VARCHAR(255),
    CONSTRAINT pk_service_charge PRIMARY KEY (ChargeID),
    CONSTRAINT fk_charge_folio FOREIGN KEY (FolioID)
        REFERENCES FOLIO_BILLING(FolioID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_charge_amount CHECK (Amount > 0)
) ENGINE=InnoDB;

-- 12. HOUSEKEEPING_LOG (weak entity; composite primary key)
CREATE TABLE HOUSEKEEPING_LOG (
    RoomID VARCHAR(10) NOT NULL,
    LogID VARCHAR(15) NOT NULL,
    EmployeeID VARCHAR(10) NOT NULL,
    LogDate DATE NOT NULL,
    CleaningStatus VARCHAR(20) NOT NULL,
    Remarks VARCHAR(255),
    CONSTRAINT pk_hsk_log PRIMARY KEY (RoomID, LogID),
    CONSTRAINT fk_log_room FOREIGN KEY (RoomID)
        REFERENCES ROOM(RoomID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_log_emp FOREIGN KEY (EmployeeID)
        REFERENCES EMPLOYEE(EmployeeID)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- SAMPLE DATA (from the supplied report, plus related rows so
-- the schema and stored programs can be tested together).
-- ============================================================

INSERT INTO HOTEL_BRANCH
    (BranchID, BranchName, City, Country, Phone, Rating)
VALUES
    ('B001', 'OmniStay Downtown', 'New York', 'USA', '555-0100', 4.8),
    ('B002', 'OmniStay Resort', 'Miami', 'USA', '555-0200', 4.6);

INSERT INTO ROOM_TYPE
    (TypeID, TypeName, BasePricePerNight, Capacity, Description)
VALUES
    ('RT01', 'Deluxe King', 200.00, 2, 'Spacious room with king bed.'),
    ('RT02', 'Family Suite', 320.00, 4, 'Suite suitable for families.');

INSERT INTO ROOM
    (RoomID, BranchID, TypeID, RoomNumber, Floor, Status)
VALUES
    ('R101', 'B001', 'RT01', '101', 1, 'Available'),
    ('R102', 'B001', 'RT02', '102', 1, 'Available'),
    ('R201', 'B002', 'RT01', '201', 2, 'Available');

INSERT INTO GUEST
    (GuestID, FirstName, LastName, Email, Street, City, State, ZipCode)
VALUES
    ('G001', 'John', 'Doe', 'john.doe@email.com',
     '123 Main St', 'New York', 'NY', '10001');

INSERT INTO GUEST_PHONE (GuestID, Phone)
VALUES ('G001', '555-9999');

INSERT INTO LOYALTY_ACCOUNT
    (LoyaltyID, GuestID, TierLevel, TotalPoints, EnrolledDate)
VALUES
    ('L1001', 'G001', 'Silver', 1500, CURRENT_DATE());

INSERT INTO EMPLOYEE
    (EmployeeID, BranchID, FirstName, LastName, Role, Salary, HireDate)
VALUES
    ('E001', 'B001', 'Alex', 'Smith', 'Housekeeping', 35000.00, '2024-01-15'),
    ('E002', 'B002', 'Taylor', 'Brown', 'Manager', 55000.00, '2023-05-10');

INSERT INTO RESERVATION
    (ReservationID, GuestID, BookingDate, CheckInDate, CheckOutDate,
     TotalAmount, Status)
VALUES
    ('RS001', 'G001', CURRENT_DATE(), CURRENT_DATE(),
     DATE_ADD(CURRENT_DATE(), INTERVAL 2 DAY), 400.00, 'Confirmed');

INSERT INTO RESERVATION_ROOM
    (ReservationID, RoomID, AllocatedRate, Nights)
VALUES ('RS001', 'R101', 200.00, 2);

INSERT INTO FOLIO_BILLING
    (FolioID, ReservationID, IssueDate, TotalTax, PaymentStatus)
VALUES ('F001', 'RS001', CURRENT_DATE(), 40.00, 'Pending');

INSERT INTO SERVICE_CHARGE
    (ChargeID, FolioID, ChargeDate, ServiceType, Amount, Description)
VALUES ('C001', 'F001', CURRENT_DATE(), 'Dining', 35.00, 'Restaurant service');

-- ============================================================
-- STORED FUNCTIONS
-- ============================================================

DELIMITER //

CREATE FUNCTION fn_CalculateTotalNights(p_ReservationID VARCHAR(15))
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_nights INT;
    SELECT DATEDIFF(CheckOutDate, CheckInDate)
      INTO v_nights
      FROM RESERVATION
     WHERE ReservationID = p_ReservationID;
    RETURN IFNULL(v_nights, 0);
END //

CREATE FUNCTION fn_CalculateFolioGrandTotal(p_FolioID VARCHAR(15))
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_room_total DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_tax DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_service_total DECIMAL(12,2) DEFAULT 0.00;

    SELECT IFNULL(SUM(rr.AllocatedRate * rr.Nights), 0.00)
      INTO v_room_total
      FROM FOLIO_BILLING fb
      JOIN RESERVATION_ROOM rr ON rr.ReservationID = fb.ReservationID
     WHERE fb.FolioID = p_FolioID;

    SELECT IFNULL(TotalTax, 0.00)
      INTO v_tax
      FROM FOLIO_BILLING
     WHERE FolioID = p_FolioID;

    SELECT IFNULL(SUM(Amount), 0.00)
      INTO v_service_total
      FROM SERVICE_CHARGE
     WHERE FolioID = p_FolioID;

    RETURN v_room_total + v_tax + v_service_total;
END //

-- ============================================================
-- CURSOR PROCEDURES
-- ============================================================

CREATE PROCEDURE sp_UpgradeLoyaltyTiers()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_loyalty_id VARCHAR(15);
    DECLARE v_points INT;
    DECLARE v_new_tier VARCHAR(20);

    DECLARE cur_loyalty CURSOR FOR
        SELECT LoyaltyID, TotalPoints FROM LOYALTY_ACCOUNT;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    OPEN cur_loyalty;

    read_loop: LOOP
        FETCH cur_loyalty INTO v_loyalty_id, v_points;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        IF v_points >= 10000 THEN
            SET v_new_tier = 'Diamond';
        ELSEIF v_points >= 5000 THEN
            SET v_new_tier = 'Platinum';
        ELSEIF v_points >= 1000 THEN
            SET v_new_tier = 'Gold';
        ELSE
            SET v_new_tier = 'Silver';
        END IF;

        UPDATE LOYALTY_ACCOUNT
           SET TierLevel = v_new_tier
         WHERE LoyaltyID = v_loyalty_id;
    END LOOP;

    CLOSE cur_loyalty;
    COMMIT;
END //

CREATE PROCEDURE sp_GenerateBranchRevenueReport()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_branch_id VARCHAR(10);
    DECLARE v_branch_name VARCHAR(100);
    DECLARE v_revenue DECIMAL(12,2);

    DECLARE cur_branch CURSOR FOR
        SELECT BranchID, BranchName FROM HOTEL_BRANCH;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS TEMP_BRANCH_REVENUE;
    CREATE TEMPORARY TABLE TEMP_BRANCH_REVENUE (
        BranchID VARCHAR(10),
        BranchName VARCHAR(100),
        TotalRoomRevenue DECIMAL(12,2)
    );

    OPEN cur_branch;

    branch_loop: LOOP
        FETCH cur_branch INTO v_branch_id, v_branch_name;
        IF v_done = 1 THEN
            LEAVE branch_loop;
        END IF;

        SELECT IFNULL(SUM(rr.AllocatedRate * rr.Nights), 0.00)
          INTO v_revenue
          FROM ROOM rm
          JOIN RESERVATION_ROOM rr ON rr.RoomID = rm.RoomID
         WHERE rm.BranchID = v_branch_id;

        INSERT INTO TEMP_BRANCH_REVENUE
        VALUES (v_branch_id, v_branch_name, v_revenue);
    END LOOP;

    CLOSE cur_branch;
    SELECT * FROM TEMP_BRANCH_REVENUE ORDER BY BranchID;
    DROP TEMPORARY TABLE IF EXISTS TEMP_BRANCH_REVENUE;
END //

-- ============================================================
-- TRANSACTIONAL STORED PROCEDURES
-- ============================================================

CREATE PROCEDURE sp_CreateReservationWithFolio(
    IN p_ReservationID VARCHAR(15),
    IN p_GuestID VARCHAR(10),
    IN p_RoomID VARCHAR(10),
    IN p_BookingDate DATE,
    IN p_CheckInDate DATE,
    IN p_CheckOutDate DATE,
    IN p_FolioID VARCHAR(15)
)
BEGIN
    DECLARE v_room_status VARCHAR(20);
    DECLARE v_rate DECIMAL(10,2);
    DECLARE v_nights INT;
    DECLARE v_total DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_CheckOutDate <= p_CheckInDate THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out date must be after check-in date';
    END IF;

    START TRANSACTION;

    SELECT r.Status, rt.BasePricePerNight
      INTO v_room_status, v_rate
      FROM ROOM r
      JOIN ROOM_TYPE rt ON rt.TypeID = r.TypeID
     WHERE r.RoomID = p_RoomID
     FOR UPDATE;

    IF v_room_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Selected room is not available';
    END IF;

    SET v_nights = DATEDIFF(p_CheckOutDate, p_CheckInDate);
    SET v_total = v_rate * v_nights;

    INSERT INTO RESERVATION
        (ReservationID, GuestID, BookingDate, CheckInDate, CheckOutDate,
         TotalAmount, Status)
    VALUES
        (p_ReservationID, p_GuestID, p_BookingDate, p_CheckInDate,
         p_CheckOutDate, v_total, 'Confirmed');

    INSERT INTO RESERVATION_ROOM
        (ReservationID, RoomID, AllocatedRate, Nights)
    VALUES (p_ReservationID, p_RoomID, v_rate, v_nights);

    INSERT INTO FOLIO_BILLING
        (FolioID, ReservationID, IssueDate, TotalTax, PaymentStatus)
    VALUES (p_FolioID, p_ReservationID, CURRENT_DATE(), 0.00, 'Pending');

    COMMIT;
    SELECT 'Reservation and folio created successfully' AS StatusMessage;
END //

CREATE PROCEDURE sp_ProcessGuestCheckout(
    IN p_ReservationID VARCHAR(15)
)
BEGIN
    DECLARE v_folio_id VARCHAR(15);
    DECLARE v_grand_total DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT FolioID
      INTO v_folio_id
      FROM FOLIO_BILLING
     WHERE ReservationID = p_ReservationID
     FOR UPDATE;

    SET v_grand_total = fn_CalculateFolioGrandTotal(v_folio_id);

    UPDATE FOLIO_BILLING
       SET PaymentStatus = 'Paid'
     WHERE FolioID = v_folio_id;

    UPDATE RESERVATION
       SET Status = 'Checked-Out'
     WHERE ReservationID = p_ReservationID;

    UPDATE ROOM r
    JOIN RESERVATION_ROOM rr ON rr.RoomID = r.RoomID
       SET r.Status = 'Cleaning'
     WHERE rr.ReservationID = p_ReservationID;

    UPDATE LOYALTY_ACCOUNT la
    JOIN RESERVATION rs ON rs.GuestID = la.GuestID
       SET la.TotalPoints = la.TotalPoints + FLOOR(v_grand_total)
     WHERE rs.ReservationID = p_ReservationID;

    COMMIT;
    SELECT v_folio_id AS FolioID, v_grand_total AS AmountSettled,
           'Checkout completed' AS StatusMessage;
END //

-- ============================================================
-- TRIGGERS
-- ============================================================

CREATE TRIGGER trg_UpdateRoomAfterCleaning
AFTER INSERT ON HOUSEKEEPING_LOG
FOR EACH ROW
BEGIN
    IF NEW.CleaningStatus = 'Completed' THEN
        UPDATE ROOM
           SET Status = 'Available'
         WHERE RoomID = NEW.RoomID;
    END IF;
END //

CREATE TRIGGER trg_GuardReservationUpdate
BEFORE UPDATE ON RESERVATION
FOR EACH ROW
BEGIN
    IF OLD.Status IN ('Checked-Out', 'Cancelled')
       AND (NEW.GuestID <> OLD.GuestID
         OR NEW.CheckInDate <> OLD.CheckInDate
         OR NEW.CheckOutDate <> OLD.CheckOutDate
         OR NEW.TotalAmount <> OLD.TotalAmount) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Finalized reservations cannot be materially edited';
    END IF;

    IF NEW.CheckOutDate <= NEW.CheckInDate THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out date must be after check-in date';
    END IF;
END //

DELIMITER ;

-- ============================================================
-- DERIVED ATTRIBUTE QUERIES / REPORTING
-- ============================================================

-- TotalNights is derived and is intentionally not stored.
SELECT ReservationID, CheckInDate, CheckOutDate,
       DATEDIFF(CheckOutDate, CheckInDate) AS TotalNights
FROM RESERVATION;

-- GrandTotal = room allocation charges + tax + service charges.
SELECT FolioID, fn_CalculateFolioGrandTotal(FolioID) AS GrandTotal
FROM FOLIO_BILLING;

-- Sample stored-program executions (uncomment to run):
-- CALL sp_UpgradeLoyaltyTiers();
-- CALL sp_GenerateBranchRevenueReport();
-- CALL sp_ProcessGuestCheckout('RS001');

-- Example housekeeping entry (uncomment to test the cleaning trigger):
-- INSERT INTO HOUSEKEEPING_LOG
-- (RoomID, LogID, EmployeeID, LogDate, CleaningStatus, Remarks)
-- VALUES ('R101', 'LOG001', 'E001', CURRENT_DATE(), 'Completed', 'Room cleaned');

-- ============================================================
-- END OF OMNISTAY DATABASE SCRIPT
-- ============================================================
