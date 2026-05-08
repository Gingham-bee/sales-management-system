-- ============================================================
-- PROJECT 03: SALES MANAGEMENT SYSTEM
-- Database: MySQL
-- ============================================================

DROP DATABASE IF EXISTS SalesManagement;
CREATE DATABASE SalesManagement CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE SalesManagement;

-- ============================================================
-- SECTION 1: TABLE STRUCTURES
-- ============================================================

CREATE TABLE Customers (
    CustomerID   INT AUTO_INCREMENT PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    Address      VARCHAR(200),
    PhoneNumber  VARCHAR(15) UNIQUE NOT NULL
);

CREATE TABLE Products (
    ProductID     INT AUTO_INCREMENT PRIMARY KEY,
    ProductName   VARCHAR(100) NOT NULL,
    Price         DECIMAL(12,2) NOT NULL CHECK (Price >= 0),
    StockQuantity INT NOT NULL DEFAULT 0 CHECK (StockQuantity >= 0)
);

CREATE TABLE Employees (
    EmployeeID   INT AUTO_INCREMENT PRIMARY KEY,
    EmployeeName VARCHAR(100) NOT NULL,
    JobTitle     VARCHAR(50) NOT NULL
);

CREATE TABLE Orders (
    OrderID    INT AUTO_INCREMENT PRIMARY KEY,
    CustomerID INT NOT NULL,
    EmployeeID INT,
    OrderDate  DATE NOT NULL DEFAULT (CURRENT_DATE),
    Status     ENUM('Pending','Processing','Shipped','Delivered','Cancelled') DEFAULT 'Pending',
    CONSTRAINT fk_order_customer FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    CONSTRAINT fk_order_employee FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
);

CREATE TABLE OrderDetails (
    OrderDetailID INT AUTO_INCREMENT PRIMARY KEY,
    OrderID       INT NOT NULL,
    ProductID     INT NOT NULL,
    Quantity      INT NOT NULL CHECK (Quantity > 0),
    SalePrice     DECIMAL(12,2) NOT NULL CHECK (SalePrice >= 0),
    CONSTRAINT fk_detail_order   FOREIGN KEY (OrderID)   REFERENCES Orders(OrderID),
    CONSTRAINT fk_detail_product FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

-- ============================================================
-- SECTION 2: SAMPLE DATA
-- ============================================================

INSERT INTO Customers (CustomerName, Address, PhoneNumber) VALUES
('Nguyen Van An',    '12 Ly Thuong Kiet, Ha Noi',      '0901234567'),
('Tran Thi Bich',   '45 Nguyen Hue, Ho Chi Minh City', '0912345678'),
('Le Quoc Cuong',   '78 Tran Phu, Da Nang',            '0923456789'),
('Pham Minh Duc',   '23 Le Loi, Can Tho',              '0934567890'),
('Hoang Thi Em',    '56 Hung Vuong, Hai Phong',        '0945678901'),
('Vu Thanh Hung',   '90 Phan Dinh Phung, Hue',         '0956789012'),
('Do Thi Lan',      '11 Ba Trieu, Ha Noi',             '0967890123'),
('Bui Van Manh',    '33 Nguyen Trai, Ha Noi',          '0978901234');

INSERT INTO Products (ProductName, Price, StockQuantity) VALUES
('Laptop Dell Inspiron 15',  15000000, 20),
('Chuot Logitech MX Master', 1200000,  50),
('Ban Phim Co Akko 3087',    1500000,  40),
('Man Hinh LG 27 inch 4K',   8500000,  15),
('Tai Nghe Sony WH-1000XM5', 7000000,  25),
('USB-C Hub 7-in-1',          450000,  80),
('Webcam Logitech C920',     1800000,  30),
('SSD Samsung 1TB',          2200000,  35),
('RAM Corsair 16GB DDR5',    1900000,  45),
('Balo Laptop Samsonite',     950000,  60);

INSERT INTO Employees (EmployeeName, JobTitle) VALUES
('Nguyen Thi Hoa',  'Sales Manager'),
('Tran Van Kiet',   'Sales Staff'),
('Le Thi Lan',      'Sales Staff'),
('Pham Van Nam',    'Inventory Staff'),
('Hoang Minh Tam',  'Customer Support');

INSERT INTO Orders (CustomerID, EmployeeID, OrderDate, Status) VALUES
(1, 2, '2025-03-01', 'Delivered'),
(2, 3, '2025-03-05', 'Delivered'),
(3, 2, '2025-03-10', 'Shipped'),
(4, 3, '2025-03-15', 'Processing'),
(5, 2, '2025-03-20', 'Pending'),
(1, 3, '2025-04-01', 'Delivered'),
(6, 2, '2025-04-05', 'Delivered'),
(7, 3, '2025-04-10', 'Cancelled'),
(8, 2, '2025-04-15', 'Shipped'),
(2, 3, '2025-04-20', 'Pending');

INSERT INTO OrderDetails (OrderID, ProductID, Quantity, SalePrice) VALUES
(1,  1, 1, 15000000),
(1,  2, 2,  1200000),
(2,  4, 1,  8500000),
(2,  5, 1,  7000000),
(3,  3, 2,  1500000),
(3,  6, 3,   450000),
(4,  7, 1,  1800000),
(4,  8, 2,  2200000),
(5,  9, 4,  1900000),
(6,  1, 1, 15000000),
(6, 10, 2,   950000),
(7,  2, 3,  1200000),
(8,  4, 1,  8500000),
(9,  5, 2,  7000000),
(10, 3, 1,  1500000);

-- ============================================================
-- SECTION 3: INDEXES
-- ============================================================

CREATE INDEX idx_customer_name    ON Customers(CustomerName);
CREATE INDEX idx_customer_phone   ON Customers(PhoneNumber);
CREATE INDEX idx_product_name     ON Products(ProductName);
CREATE INDEX idx_order_date       ON Orders(OrderDate);
CREATE INDEX idx_order_status     ON Orders(Status);
CREATE INDEX idx_order_customer   ON Orders(CustomerID);
CREATE INDEX idx_detail_order     ON OrderDetails(OrderID);
CREATE INDEX idx_detail_product   ON OrderDetails(ProductID);

-- ============================================================
-- SECTION 4: VIEWS
-- ============================================================

-- View 1: Sales Report (doanh thu theo từng đơn hàng)
CREATE VIEW vw_SalesReport AS
SELECT
    o.OrderID,
    o.OrderDate,
    c.CustomerName,
    e.EmployeeName AS SalesPerson,
    o.Status,
    SUM(od.Quantity * od.SalePrice) AS TotalAmount
FROM Orders o
JOIN Customers    c  ON o.CustomerID = c.CustomerID
LEFT JOIN Employees e ON o.EmployeeID = e.EmployeeID
JOIN OrderDetails od ON o.OrderID = od.OrderID
GROUP BY o.OrderID, o.OrderDate, c.CustomerName, e.EmployeeName, o.Status;

-- View 2: Daily Orders (đơn hàng hôm nay)
CREATE VIEW vw_DailyOrders AS
SELECT
    o.OrderID,
    c.CustomerName,
    c.PhoneNumber,
    o.Status,
    SUM(od.Quantity * od.SalePrice) AS TotalAmount
FROM Orders o
JOIN Customers    c  ON o.CustomerID = c.CustomerID
JOIN OrderDetails od ON o.OrderID    = od.OrderID
WHERE o.OrderDate = CURRENT_DATE
GROUP BY o.OrderID, c.CustomerName, c.PhoneNumber, o.Status;

-- View 3: Product Inventory Status (tình trạng tồn kho)
CREATE VIEW vw_InventoryStatus AS
SELECT
    ProductID,
    ProductName,
    Price,
    StockQuantity,
    CASE
        WHEN StockQuantity = 0   THEN 'Out of Stock'
        WHEN StockQuantity < 10  THEN 'Low Stock'
        ELSE 'In Stock'
    END AS StockStatus
FROM Products;

-- View 4: Top Selling Products
CREATE VIEW vw_TopSellingProducts AS
SELECT
    p.ProductID,
    p.ProductName,
    SUM(od.Quantity)                  AS TotalSold,
    SUM(od.Quantity * od.SalePrice)   AS TotalRevenue
FROM Products p
JOIN OrderDetails od ON p.ProductID = od.ProductID
JOIN Orders       o  ON od.OrderID  = o.OrderID
WHERE o.Status != 'Cancelled'
GROUP BY p.ProductID, p.ProductName
ORDER BY TotalRevenue DESC;

-- ============================================================
-- SECTION 5: STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- SP 1: Tạo đơn hàng mới
CREATE PROCEDURE sp_CreateOrder(
    IN  p_CustomerID INT,
    IN  p_EmployeeID INT,
    OUT p_OrderID    INT
)
BEGIN
    INSERT INTO Orders (CustomerID, EmployeeID, OrderDate, Status)
    VALUES (p_CustomerID, p_EmployeeID, CURRENT_DATE, 'Pending');
    SET p_OrderID = LAST_INSERT_ID();
END$$

-- SP 2: Thêm sản phẩm vào đơn hàng & trừ tồn kho
CREATE PROCEDURE sp_AddOrderDetail(
    IN p_OrderID   INT,
    IN p_ProductID INT,
    IN p_Quantity  INT
)
BEGIN
    DECLARE v_Price        DECIMAL(12,2);
    DECLARE v_Stock        INT;
    DECLARE v_OrderStatus  VARCHAR(20);

    -- Lấy giá và tồn kho
    SELECT Price, StockQuantity INTO v_Price, v_Stock
    FROM Products WHERE ProductID = p_ProductID;

    -- Kiểm tra tồn kho
    IF v_Stock < p_Quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Not enough stock';
    END IF;

    -- Kiểm tra trạng thái đơn hàng
    SELECT Status INTO v_OrderStatus FROM Orders WHERE OrderID = p_OrderID;
    IF v_OrderStatus NOT IN ('Pending', 'Processing') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot modify order in current status';
    END IF;

    INSERT INTO OrderDetails (OrderID, ProductID, Quantity, SalePrice)
    VALUES (p_OrderID, p_ProductID, p_Quantity, v_Price);

    UPDATE Products SET StockQuantity = StockQuantity - p_Quantity
    WHERE ProductID = p_ProductID;
END$$

-- SP 3: Cập nhật trạng thái đơn hàng
CREATE PROCEDURE sp_UpdateOrderStatus(
    IN p_OrderID INT,
    IN p_Status  VARCHAR(20)
)
BEGIN
    UPDATE Orders SET Status = p_Status WHERE OrderID = p_OrderID;
END$$

-- SP 4: Báo cáo doanh thu theo khoảng thời gian
CREATE PROCEDURE sp_SalesReportByPeriod(
    IN p_StartDate DATE,
    IN p_EndDate   DATE
)
BEGIN
    SELECT
        o.OrderDate,
        COUNT(DISTINCT o.OrderID)           AS TotalOrders,
        SUM(od.Quantity * od.SalePrice)     AS TotalRevenue,
        AVG(od.Quantity * od.SalePrice)     AS AvgOrderValue
    FROM Orders o
    JOIN OrderDetails od ON o.OrderID = od.OrderID
    WHERE o.OrderDate BETWEEN p_StartDate AND p_EndDate
      AND o.Status != 'Cancelled'
    GROUP BY o.OrderDate
    ORDER BY o.OrderDate;
END$$

DELIMITER ;

-- ============================================================
-- SECTION 6: USER DEFINED FUNCTIONS
-- ============================================================

DELIMITER $$

-- Function 1: Tính tổng tiền một đơn hàng
CREATE FUNCTION fn_GetOrderTotal(p_OrderID INT)
RETURNS DECIMAL(15,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Total DECIMAL(15,2);
    SELECT COALESCE(SUM(Quantity * SalePrice), 0)
    INTO v_Total
    FROM OrderDetails
    WHERE OrderID = p_OrderID;
    RETURN v_Total;
END$$

-- Function 2: Tính discount dựa trên tổng tiền
CREATE FUNCTION fn_GetDiscount(p_OrderTotal DECIMAL(15,2))
RETURNS DECIMAL(5,2)
DETERMINISTIC
BEGIN
    DECLARE v_Discount DECIMAL(5,2);
    IF    p_OrderTotal >= 50000000 THEN SET v_Discount = 15.00;
    ELSEIF p_OrderTotal >= 20000000 THEN SET v_Discount = 10.00;
    ELSEIF p_OrderTotal >= 10000000 THEN SET v_Discount =  5.00;
    ELSE                                 SET v_Discount =  0.00;
    END IF;
    RETURN v_Discount;
END$$

-- Function 3: Tính tiền sau discount
CREATE FUNCTION fn_GetFinalPrice(p_OrderID INT)
RETURNS DECIMAL(15,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Total    DECIMAL(15,2);
    DECLARE v_Discount DECIMAL(5,2);
    SET v_Total    = fn_GetOrderTotal(p_OrderID);
    SET v_Discount = fn_GetDiscount(v_Total);
    RETURN v_Total * (1 - v_Discount / 100);
END$$

DELIMITER ;

-- ============================================================
-- SECTION 7: TRIGGERS
-- ============================================================

DELIMITER $$

-- Trigger 1: Trừ tồn kho khi thêm OrderDetail (INSERT)
CREATE TRIGGER trg_AfterInsertOrderDetail
AFTER INSERT ON OrderDetails
FOR EACH ROW
BEGIN
    UPDATE Products
    SET StockQuantity = StockQuantity - NEW.Quantity
    WHERE ProductID = NEW.ProductID;
END$$

-- Trigger 2: Hoàn trả tồn kho khi xóa OrderDetail (DELETE)
CREATE TRIGGER trg_AfterDeleteOrderDetail
AFTER DELETE ON OrderDetails
FOR EACH ROW
BEGIN
    UPDATE Products
    SET StockQuantity = StockQuantity + OLD.Quantity
    WHERE ProductID = OLD.ProductID;
END$$

-- Trigger 3: Khi đơn hàng bị Cancelled → hoàn trả tồn kho
CREATE TRIGGER trg_AfterUpdateOrderStatus
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF NEW.Status = 'Cancelled' AND OLD.Status != 'Cancelled' THEN
        UPDATE Products p
        JOIN OrderDetails od ON p.ProductID = od.ProductID
        SET p.StockQuantity = p.StockQuantity + od.Quantity
        WHERE od.OrderID = NEW.OrderID;
    END IF;
    -- Nếu khôi phục từ Cancelled → trừ lại
    IF OLD.Status = 'Cancelled' AND NEW.Status != 'Cancelled' THEN
        UPDATE Products p
        JOIN OrderDetails od ON p.ProductID = od.ProductID
        SET p.StockQuantity = p.StockQuantity - od.Quantity
        WHERE od.OrderID = NEW.OrderID;
    END IF;
END$$

DELIMITER ;

-- ============================================================
-- SECTION 8: DATABASE SECURITY
-- ============================================================

-- Tạo user chỉ đọc (ví dụ: dùng cho báo cáo)
CREATE USER IF NOT EXISTS 'sales_readonly'@'localhost' IDENTIFIED BY 'ReadOnly@2025!';
GRANT SELECT ON SalesManagement.* TO 'sales_readonly'@'localhost';

-- Tạo user nhân viên bán hàng (CRUD cơ bản)
CREATE USER IF NOT EXISTS 'sales_staff'@'localhost' IDENTIFIED BY 'Staff@2025!';
GRANT SELECT, INSERT, UPDATE ON SalesManagement.Customers    TO 'sales_staff'@'localhost';
GRANT SELECT, INSERT, UPDATE ON SalesManagement.Orders       TO 'sales_staff'@'localhost';
GRANT SELECT, INSERT, UPDATE ON SalesManagement.OrderDetails TO 'sales_staff'@'localhost';
GRANT SELECT                 ON SalesManagement.Products     TO 'sales_staff'@'localhost';

-- Tạo user admin đầy đủ quyền
CREATE USER IF NOT EXISTS 'sales_admin'@'localhost' IDENTIFIED BY 'Admin@2025!';
GRANT ALL PRIVILEGES ON SalesManagement.* TO 'sales_admin'@'localhost';

FLUSH PRIVILEGES;

-- ============================================================
-- SECTION 9: QUICK TEST QUERIES
-- ============================================================

-- Xem báo cáo doanh thu
SELECT * FROM vw_SalesReport;

-- Xem tồn kho
SELECT * FROM vw_InventoryStatus;

-- Xem sản phẩm bán chạy
SELECT * FROM vw_TopSellingProducts;

-- Tính tổng tiền + discount đơn hàng #1
SELECT
    fn_GetOrderTotal(1)  AS TotalAmount,
    fn_GetDiscount(fn_GetOrderTotal(1)) AS DiscountPct,
    fn_GetFinalPrice(1)  AS FinalPrice;

-- Gọi stored procedure báo cáo theo kỳ
CALL sp_SalesReportByPeriod('2025-03-01', '2025-04-30');
