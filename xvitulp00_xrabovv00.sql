-- SQL Script for creating database schema based on the provided ER diagram
-- Implementation of generalization/specialization and special constraints
-- Authors: xvitulp00, xrabovv00 (xvitulp00@fit.vutbr.cz, xrabovv00@fit.vutbr.cz)

-- Drop existing tables if they exist (in reverse order of creation to handle foreign keys)
DROP TABLE IF EXISTS Invoice CASCADE;
DROP TABLE IF EXISTS Request CASCADE;
DROP TABLE IF EXISTS Order_Table CASCADE; -- Using Order_Table instead of Order as Order is a reserved keyword
DROP TABLE IF EXISTS Customer CASCADE;
DROP TABLE IF EXISTS Department CASCADE;
DROP TABLE IF EXISTS Administrator CASCADE;
DROP TABLE IF EXISTS Responsible_Employee CASCADE;
DROP TABLE IF EXISTS Employee CASCADE;
DROP TABLE IF EXISTS Person CASCADE;

-- Drop sequences if they exist
DROP SEQUENCE IF EXISTS person_id_seq;
DROP SEQUENCE IF EXISTS department_id_seq;
DROP SEQUENCE IF EXISTS order_id_seq;
DROP SEQUENCE IF EXISTS request_id_seq;
DROP SEQUENCE IF EXISTS invoice_id_seq;
DROP SEQUENCE IF EXISTS customer_id_seq;

-- Create sequences for automatic ID generation
CREATE SEQUENCE person_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE department_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE order_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE request_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE invoice_id_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE customer_id_seq START WITH 1 INCREMENT BY 1;

-- Create Person table (superclass in generalization/specialization)
CREATE TABLE Person (
    ID_Employee INTEGER PRIMARY KEY DEFAULT nextval('person_id_seq'),
    Salary DECIMAL(10, 2) NOT NULL,
    Title VARCHAR(100),
    Specialization VARCHAR(100)
);

-- Create Employee table (subclass in generalization/specialization)
-- Note on generalization/specialization: We're using the "Single Table per Class Hierarchy" approach
-- where the subclass (Employee) references the superclass (Person) via a foreign key.
-- This approach maintains the integrity of the inheritance relationship while
-- allowing specific attributes for the subclass.
CREATE TABLE Employee (
    ID_Employee INTEGER PRIMARY KEY,
    FOREIGN KEY (ID_Employee) REFERENCES Person(ID_Employee)
);

-- Create Responsible_Employee table (subclass inheriting from Employee)
CREATE TABLE Responsible_Employee (
    ID_Employee INTEGER PRIMARY KEY,
    Number_of_orders INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (ID_Employee) REFERENCES Employee(ID_Employee)
);

-- Create Administrator table
CREATE TABLE Administrator (
    ID_Administrator INTEGER PRIMARY KEY DEFAULT nextval('person_id_seq'),
    -- Administrator can edit itself and Person
    FOREIGN KEY (ID_Administrator) REFERENCES Person(ID_Employee)
);

-- Create Department table
CREATE TABLE Department (
    ID_Department INTEGER PRIMARY KEY DEFAULT nextval('department_id_seq'),
    Brief_description VARCHAR(200) NOT NULL,
    Room VARCHAR(50) NOT NULL,
    Manager INTEGER,
    FOREIGN KEY (Manager) REFERENCES Employee(ID_Employee)
);

-- Create Customer table with CHECK constraint for a special column (ICO - Czech Company ID)
-- ICO is an 8-digit number that must pass a specific validation algorithm
CREATE TABLE Customer (
    ID_Customer INTEGER PRIMARY KEY DEFAULT nextval('customer_id_seq'),
    ICO CHAR(8) NOT NULL CHECK (
        LENGTH(ICO) = 8 AND 
        ICO ~ '^[0-9]{8}$' AND
        -- Below is a simplified validity check for ICO
        -- Real validation would involve weighted sum calculation
        -- This is a basic check that the first 7 digits have a relationship with the 8th
        (CAST(SUBSTRING(ICO, 8, 1) AS INTEGER) = 
            (11 - ((
                8 * CAST(SUBSTRING(ICO, 1, 1) AS INTEGER) +
                7 * CAST(SUBSTRING(ICO, 2, 1) AS INTEGER) +
                6 * CAST(SUBSTRING(ICO, 3, 1) AS INTEGER) +
                5 * CAST(SUBSTRING(ICO, 4, 1) AS INTEGER) +
                4 * CAST(SUBSTRING(ICO, 5, 1) AS INTEGER) +
                3 * CAST(SUBSTRING(ICO, 6, 1) AS INTEGER) +
                2 * CAST(SUBSTRING(ICO, 7, 1) AS INTEGER)
            ) % 11)) % 10)
    ),
    Name_of_customer VARCHAR(100) NOT NULL,
    Surname_of_customer VARCHAR(100) NOT NULL
);

-- Create Order table
CREATE TABLE Order_Table (
    ID_Order INTEGER PRIMARY KEY DEFAULT nextval('order_id_seq'),
    Date_of_order_placement DATE NOT NULL,
    Delivery_term INTEGER NOT NULL CHECK (Delivery_term > 0), -- in days
    Order_status VARCHAR(50) NOT NULL CHECK (Order_status IN ('New', 'Processing', 'Shipped', 'Delivered', 'Cancelled')),
    Customer_ID INTEGER NOT NULL,
    FOREIGN KEY (Customer_ID) REFERENCES Customer(ID_Customer)
);

-- Create Request table
CREATE TABLE Request (
    ID_Request INTEGER PRIMARY KEY DEFAULT nextval('request_id_seq'),
    Type_of_request VARCHAR(50) NOT NULL,
    Price DECIMAL(10, 2) NOT NULL CHECK (Price >= 0),
    Validity_period INTEGER CHECK (Validity_period > 0), -- in days
    Number_of_staff INTEGER NOT NULL CHECK (Number_of_staff > 0),
    Request_status VARCHAR(50) NOT NULL CHECK (Request_status IN ('Pending', 'Approved', 'Rejected', 'Completed')),
    Department_ID INTEGER NOT NULL,
    Responsible_Employee_ID INTEGER NOT NULL,
    FOREIGN KEY (Department_ID) REFERENCES Department(ID_Department),
    FOREIGN KEY (Responsible_Employee_ID) REFERENCES Responsible_Employee(ID_Employee)
);

-- Create Invoice table
CREATE TABLE Invoice (
    ID_Invoice INTEGER PRIMARY KEY DEFAULT nextval('invoice_id_seq'),
    Issue_date DATE NOT NULL,
    Request_ID INTEGER NOT NULL,
    Responsible_Employee_ID INTEGER,
    FOREIGN KEY (Request_ID) REFERENCES Request(ID_Request),
    FOREIGN KEY (Responsible_Employee_ID) REFERENCES Responsible_Employee(ID_Employee)
);

-- Add relationship between Administrator and Department (Administrator edits Department)
ALTER TABLE Department ADD COLUMN Administrator_ID INTEGER REFERENCES Administrator(ID_Administrator);

-- Add relationship between Employee and Department (Employee works in Department)
ALTER TABLE Employee ADD COLUMN Department_ID INTEGER REFERENCES Department(ID_Department);

-- Add relationship between Order and Request (Order contains Request)
CREATE TABLE Order_Request (
    Order_ID INTEGER,
    Request_ID INTEGER,
    PRIMARY KEY (Order_ID, Request_ID),
    FOREIGN KEY (Order_ID) REFERENCES Order_Table(ID_Order),
    FOREIGN KEY (Request_ID) REFERENCES Request(ID_Request)
);

-- Insert sample data
-- Insert Persons (including those who will be Employees and Administrators)
INSERT INTO Person (Salary, Title, Specialization) VALUES
    (65000.00, 'Mr.', 'Management'),             -- ID: 1 (Will be Administrator)
    (45000.00, 'Ms.', 'HR'),                     -- ID: 2 (Employee)
    (55000.00, 'Mr.', 'Finance'),                -- ID: 3 (Employee)
    (62000.00, 'Ms.', 'Operations'),             -- ID: 4 (Employee & Manager)
    (48000.00, 'Mr.', 'Production'),             -- ID: 5 (Responsible Employee)
    (51000.00, 'Ms.', 'Customer Service'),       -- ID: 6 (Responsible Employee)
    (57000.00, 'Mr.', 'IT');                     -- ID: 7 (Administrator)

-- Insert Employees
INSERT INTO Employee (ID_Employee) VALUES (2), (3), (4), (5), (6), (7);

-- Insert Administrators
INSERT INTO Administrator (ID_Administrator) VALUES (1), (7);

-- Insert Departments
INSERT INTO Department (Brief_description, Room, Manager, Administrator_ID) VALUES
    ('Human Resources', 'A101', 2, 1),          -- ID: 1
    ('Finance Department', 'B202', 3, 1),       -- ID: 2
    ('Operations', 'C303', 4, 7);               -- ID: 3

-- Update Employees with their Department
UPDATE Employee SET Department_ID = 1 WHERE ID_Employee = 2;
UPDATE Employee SET Department_ID = 2 WHERE ID_Employee = 3;
UPDATE Employee SET Department_ID = 3 WHERE ID_Employee = 4;
UPDATE Employee SET Department_ID = 3 WHERE ID_Employee = 5;
UPDATE Employee SET Department_ID = 1 WHERE ID_Employee = 6;

-- Insert Responsible Employees
INSERT INTO Responsible_Employee (ID_Employee, Number_of_orders) VALUES
    (5, 3),
    (6, 2);

-- Insert Customers with valid ICO numbers (Czech Company IDs)
INSERT INTO Customer (ICO, Name_of_customer, Surname_of_customer) VALUES
    ('25596641', 'Petr', 'Novák'),      -- Valid ICO for demonstration
    ('00006947', 'Jana', 'Svobodová'),  -- Valid ICO for demonstration
    ('45274649', 'Martin', 'Kovář');    -- Valid ICO for demonstration

-- Insert Orders
INSERT INTO Order_Table (Date_of_order_placement, Delivery_term, Order_status, Customer_ID) VALUES
    ('2025-01-15', 10, 'Processing', 1),
    ('2025-02-01', 5, 'Delivered', 2),
    ('2025-03-10', 7, 'New', 3);

-- Insert Requests
INSERT INTO Request (Type_of_request, Price, Validity_period, Number_of_staff, Request_status, Department_ID, Responsible_Employee_ID) VALUES
    ('Equipment', 1500.00, 30, 2, 'Approved', 3, 5),
    ('Training', 800.00, 60, 5, 'Pending', 1, 6),
    ('Consultation', 2000.00, 45, 1, 'Completed', 2, 5),
    ('Software', 3500.00, 90, 3, 'Approved', 3, 5);

-- Connect Orders and Requests
INSERT INTO Order_Request (Order_ID, Request_ID) VALUES
    (1, 1),
    (1, 4),
    (2, 3),
    (3, 2);

-- Insert Invoices
INSERT INTO Invoice (Issue_date, Request_ID, Responsible_Employee_ID) VALUES
    ('2025-01-20', 1, 5),
    ('2025-02-15', 3, 5),
    ('2025-03-15', 4, 5);

-- SELECT queries demonstrating various SQL features

-- 1. Query joining two tables: Find all employees with their department information
-- This query shows which employees work in which departments
SELECT e.ID_Employee, p.Title, p.Specialization, d.Brief_description AS Department
FROM Employee e
JOIN Person p ON e.ID_Employee = p.ID_Employee
JOIN Department d ON e.Department_ID = d.ID_Department;

-- 2. Query joining two tables: Find all requests with their responsible employees
-- This query shows which employee is responsible for each request
SELECT r.ID_Request, r.Type_of_request, r.Price, p.ID_Employee, p.Title, p.Specialization
FROM Request r
JOIN Responsible_Employee re ON r.Responsible_Employee_ID = re.ID_Employee
JOIN Person p ON re.ID_Employee = p.ID_Employee;

-- 3. Query joining three tables: Find all orders with their requests and customers
-- This query shows complete order information including customer details and associated requests
SELECT o.ID_Order, o.Date_of_order_placement, o.Order_status,
       c.Name_of_customer, c.Surname_of_customer,
       r.Type_of_request, r.Price
FROM Order_Table o
JOIN Customer c ON o.Customer_ID = c.ID_Customer
JOIN Order_Request orr ON o.ID_Order = orr.Order_ID
JOIN Request r ON orr.Request_ID = r.ID_Request;

-- 4. Query with GROUP BY and aggregate function: Calculate total price of requests per department
-- This query shows the total value of requests handled by each department
SELECT d.Brief_description AS Department, 
       COUNT(r.ID_Request) AS Number_of_Requests,
       SUM(r.Price) AS Total_Price
FROM Department d
JOIN Request r ON d.ID_Department = r.Department_ID
GROUP BY d.Brief_description;

-- 5. Query with GROUP BY and aggregate function: Find average salary per department
-- This query shows the average salary of employees in each department
SELECT d.Brief_description AS Department,
       AVG(p.Salary) AS Average_Salary,
       COUNT(e.ID_Employee) AS Number_of_Employees
FROM Department d
JOIN Employee e ON d.ID_Department = e.Department_ID
JOIN Person p ON e.ID_Employee = p.ID_Employee
GROUP BY d.Brief_description;

-- 6. Query with EXISTS: Find customers who have placed orders
-- This query identifies customers who have made at least one order
SELECT c.Name_of_customer, c.Surname_of_customer
FROM Customer c
WHERE EXISTS (
    SELECT 1
    FROM Order_Table o
    WHERE o.Customer_ID = c.ID_Customer
);

-- 7. Query with IN and nested SELECT: Find employees who are responsible for requests with price above average of all requests
-- This query shows employees who handle high-value requests
SELECT p.Title, p.ID_Employee, p.Specialization, re.Number_of_orders
FROM Person p
JOIN Responsible_Employee re ON p.ID_Employee = re.ID_Employee
WHERE re.ID_Employee IN (
    SELECT r.Responsible_Employee_ID
    FROM Request r
    WHERE r.Price > (
        SELECT AVG(Price)
        FROM Request
    )
);

-- POKROČILÉ SQL FUNKCE

-- 1. TRIGGERY

-- Trigger pro automatickou aktualizaci počtu objednávek u Responsible_Employee
DROP TRIGGER IF EXISTS update_orders_count ON Order_Request;

CREATE OR REPLACE FUNCTION update_responsible_employee_orders()
RETURNS TRIGGER AS $$
DECLARE
    v_responsible_employee_id INTEGER;
BEGIN
    -- Získání Responsible_Employee_ID z tabulky Request
    SELECT Responsible_Employee_ID INTO v_responsible_employee_id
    FROM Request
    WHERE ID_Request = NEW.Request_ID;

    IF TG_OP = 'INSERT' THEN
        UPDATE Responsible_Employee
        SET Number_of_orders = Number_of_orders + 1
        WHERE ID_Employee = v_responsible_employee_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE Responsible_Employee
        SET Number_of_orders = Number_of_orders - 1
        WHERE ID_Employee = v_responsible_employee_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_orders_count
AFTER INSERT OR DELETE ON Order_Request
FOR EACH ROW
EXECUTE FUNCTION update_responsible_employee_orders();

-- Trigger pro kontrolu platnosti ICO při vkládání/aktualizaci
CREATE OR REPLACE FUNCTION validate_ico()
RETURNS TRIGGER AS $$
DECLARE
    ico_sum INTEGER;
BEGIN
    -- Kontrola délky
    IF LENGTH(NEW.ICO) != 8 THEN
        RAISE EXCEPTION 'ICO musí mít přesně 8 číslic';
    END IF;
    
    -- Kontrola, zda jsou všechny znaky číslice
    IF NOT NEW.ICO ~ '^[0-9]{8}$' THEN
        RAISE EXCEPTION 'ICO může obsahovat pouze číslice';
    END IF;
    
    -- Výpočet kontrolní číslice
    ico_sum := (
        8 * CAST(SUBSTRING(NEW.ICO, 1, 1) AS INTEGER) +
        7 * CAST(SUBSTRING(NEW.ICO, 2, 1) AS INTEGER) +
        6 * CAST(SUBSTRING(NEW.ICO, 3, 1) AS INTEGER) +
        5 * CAST(SUBSTRING(NEW.ICO, 4, 1) AS INTEGER) +
        4 * CAST(SUBSTRING(NEW.ICO, 5, 1) AS INTEGER) +
        3 * CAST(SUBSTRING(NEW.ICO, 6, 1) AS INTEGER) +
        2 * CAST(SUBSTRING(NEW.ICO, 7, 1) AS INTEGER)
    );
    
    -- Kontrola kontrolní číslice
    IF CAST(SUBSTRING(NEW.ICO, 8, 1) AS INTEGER) != ((11 - (ico_sum % 11)) % 10) THEN
        RAISE EXCEPTION 'Neplatné ICO - chybná kontrolní číslice';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_ico
BEFORE INSERT OR UPDATE ON Customer
FOR EACH ROW
EXECUTE FUNCTION validate_ico();

-- 2. ULOŽENÉ PROCEDURY

-- Procedura pro komplexní zpracování objednávky
CREATE OR REPLACE PROCEDURE process_order(
    p_order_id INTEGER,
    p_new_status VARCHAR(50)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_request RECORD;
    v_cursor CURSOR FOR
        SELECT r.*
        FROM Request r
        JOIN Order_Request orr ON r.ID_Request = orr.Request_ID
        WHERE orr.Order_ID = p_order_id;
BEGIN
    -- Otevření kurzoru
    OPEN v_cursor;
    
    -- Aktualizace stavu objednávky
    UPDATE Order_Table
    SET Order_status = p_new_status
    WHERE ID_Order = p_order_id;
    
    -- Zpracování všech požadavků v objednávce
    LOOP
        FETCH v_cursor INTO v_request;
        EXIT WHEN NOT FOUND;
        
        -- Aktualizace stavu požadavku
        UPDATE Request
        SET Request_status = 'Completed'
        WHERE ID_Request = v_request.ID_Request;
        
        -- Vytvoření faktury
        INSERT INTO Invoice (Issue_date, Request_ID, Responsible_Employee_ID)
        VALUES (CURRENT_DATE, v_request.ID_Request, v_request.Responsible_Employee_ID);
    END LOOP;
    
    -- Zavření kurzoru
    CLOSE v_cursor;
    
    EXCEPTION
        WHEN OTHERS THEN
            RAISE EXCEPTION 'Chyba při zpracování objednávky: %', SQLERRM;
END;
$$;

-- Procedura pro správu zaměstnanců
CREATE OR REPLACE PROCEDURE manage_employee(
    p_employee_id INTEGER,
    p_new_salary DECIMAL(10,2),
    p_new_department_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_employee_exists BOOLEAN;
    v_department_exists BOOLEAN;
BEGIN
    -- Kontrola existence zaměstnance
    SELECT EXISTS(SELECT 1 FROM Employee WHERE ID_Employee = p_employee_id) INTO v_employee_exists;
    IF NOT v_employee_exists THEN
        RAISE EXCEPTION 'Zaměstnanec s ID % neexistuje', p_employee_id;
    END IF;
    
    -- Kontrola existence oddělení
    SELECT EXISTS(SELECT 1 FROM Department WHERE ID_Department = p_new_department_id) INTO v_department_exists;
    IF NOT v_department_exists THEN
        RAISE EXCEPTION 'Oddělení s ID % neexistuje', p_new_department_id;
    END IF;
    
    -- Aktualizace platu
    UPDATE Person
    SET Salary = p_new_salary
    WHERE ID_Employee = p_employee_id;
    
    -- Aktualizace oddělení
    UPDATE Employee
    SET Department_ID = p_new_department_id
    WHERE ID_Employee = p_employee_id;
    
    EXCEPTION
        WHEN OTHERS THEN
            RAISE EXCEPTION 'Chyba při správě zaměstnance: %', SQLERRM;
END;
$$;


-- 4. PŘÍSTUPOVÁ PRÁVA

-- Udělení práv druhému členu týmu
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO xrabovv00;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO xrabovv00;

-- 5. MATERIALIZOVANÝ POHLED

-- Vytvoření materializovaného pohledu pro druhého člena týmu
CREATE MATERIALIZED VIEW xrabovv00.department_performance AS
SELECT 
    d.ID_Department,
    d.Brief_description,
    COUNT(r.ID_Request) AS total_requests,
    SUM(r.Price) AS total_revenue,
    AVG(r.Price) AS average_request_value
FROM Department d
LEFT JOIN Request r ON d.ID_Department = r.Department_ID
GROUP BY d.ID_Department, d.Brief_description;

-- 6. KOMPLEXNÍ DOTAZ S WITH A CASE

-- Tento dotaz analyzuje výkonnost oddělení a získává následující data:
-- 1. Základní informace o oddělení (ID a název)
-- 2. Metriky výkonnosti:
--    - Počet požadavků na oddělení
--    - Celkový příjem z požadavků
--    - Počet odpovědných zaměstnanců
-- 3. Kategorizace výkonnosti:
--    - Úroveň aktivity (žádná/nízká/střední/vysoká) podle počtu požadavků
--    - Úroveň příjmu (žádný/nízký/střední/vysoký) podle celkového příjmu
-- Výsledky jsou seřazeny sestupně podle celkového příjmu
WITH DepartmentStats AS (
    SELECT 
        d.ID_Department,
        d.Brief_description,
        COUNT(r.ID_Request) AS request_count,
        SUM(r.Price) AS total_revenue,
        COUNT(DISTINCT re.ID_Employee) AS responsible_employees
    FROM Department d
    LEFT JOIN Request r ON d.ID_Department = r.Department_ID
    LEFT JOIN Responsible_Employee re ON r.Responsible_Employee_ID = re.ID_Employee
    GROUP BY d.ID_Department, d.Brief_description
)
SELECT 
    ds.Brief_description AS Department,
    ds.request_count AS "Počet požadavků",
    ds.total_revenue AS "Celkový příjem",
    ds.responsible_employees AS "Počet odpovědných zaměstnanců",
    CASE 
        WHEN ds.request_count = 0 THEN 'Žádné požadavky'
        WHEN ds.request_count < 5 THEN 'Nízká aktivita'
        WHEN ds.request_count < 10 THEN 'Střední aktivita'
        ELSE 'Vysoká aktivita'
    END AS "Úroveň aktivity",
    CASE 
        WHEN ds.total_revenue = 0 THEN 'Žádný příjem'
        WHEN ds.total_revenue < 5000 THEN 'Nízký příjem'
        WHEN ds.total_revenue < 10000 THEN 'Střední příjem'
        ELSE 'Vysoký příjem'
    END AS "Úroveň příjmu"
FROM DepartmentStats ds
ORDER BY ds.total_revenue DESC;

-- DEMONSTRACE EXPLAIN PLAN

-- Před vytvořením indexu
-- Vysvětlení výsledku:
-- 1. Pro malé tabulky (málo řádků) je sekvenční prohledávání rychlejší
-- 2. V našem případě máme jen 4 řádky v tabulce Request
-- 3. Planning Time: 0.060 ms, Execution Time: 0.038 ms
EXPLAIN ANALYZE
SELECT d.Brief_description, COUNT(r.ID_Request), SUM(r.Price)
FROM Department d
JOIN Request r ON d.ID_Department = r.Department_ID
WHERE r.Request_status = 'Completed'
GROUP BY d.Brief_description;

-- Vytvoření indexu pro optimalizaci dotazu
CREATE INDEX idx_request_department_status ON Request(Department_ID, Request_status);

-- Po vytvoření indexu
-- Vysvětlení výsledku:
-- 1. Index se nepoužil, protože pro malé tabulky je Seq Scan efektivnější
-- 2. Planning Time je delší (0.175 ms), protože databáze musí zvážit více možností
-- 3. Execution Time je delší (0.138 ms), protože přidání indexu přidává režii
-- 4. Indexy jsou výhodné hlavně pro velké tabulky s tisíci řádky
EXPLAIN ANALYZE
SELECT d.Brief_description, COUNT(r.ID_Request), SUM(r.Price)
FROM Department d
JOIN Request r ON d.ID_Department = r.Department_ID
WHERE r.Request_status = 'Completed'
GROUP BY d.Brief_description;

-- DEMONSTRACE TRIGGERŮ A PROCEDUR

-- Demonstrace triggeru pro aktualizaci počtu objednávek
-- Nejprve zobrazíme původní stav
SELECT * FROM Responsible_Employee WHERE ID_Employee = 5;

-- Vložíme nový záznam s neexistující kombinací
INSERT INTO Order_Request (Order_ID, Request_ID) VALUES (2, 1);

-- Zobrazíme aktualizovaný stav
SELECT * FROM Responsible_Employee WHERE ID_Employee = 5;

-- Demonstrace triggeru pro validaci ICO
INSERT INTO Customer (ICO, Name_of_customer, Surname_of_customer) 
VALUES ('12345678', 'Test', 'User');

-- Demonstrace procedury pro zpracování objednávky
CALL process_order(1, 'Processing');
-- Ověření výsledků:
SELECT o.ID_Order, o.Order_status, r.Request_status, i.Issue_date
FROM Order_Table o
JOIN Order_Request orr ON o.ID_Order = orr.Order_ID
JOIN Request r ON orr.Request_ID = r.ID_Request
LEFT JOIN Invoice i ON r.ID_Request = i.Request_ID
WHERE o.ID_Order = 1;

-- Demonstrace procedury pro správu zaměstnanců
CALL manage_employee(2, 50000.00, 2);
-- Ověření výsledků:
SELECT p.ID_Employee, p.Salary, e.Department_ID, d.Brief_description
FROM Person p
JOIN Employee e ON p.ID_Employee = e.ID_Employee
JOIN Department d ON e.Department_ID = d.ID_Department
WHERE p.ID_Employee = 2;