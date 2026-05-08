-- ============================================================
-- SECTION 9: BACKUP & DISASTER RECOVERY
-- ============================================================
USE SalesManagement;

-- ────────────────────────────────────────────
-- 9.1  Bảng ghi log backup (audit trail)
-- ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS BackupLog (
    LogID       INT AUTO_INCREMENT PRIMARY KEY,
    BackupType  ENUM('FULL','INCREMENTAL','DIFFERENTIAL') NOT NULL,
    BackupTime  DATETIME DEFAULT CURRENT_TIMESTAMP,
    BackedUpBy  VARCHAR(50),
    FilePath    VARCHAR(255),
    Status      ENUM('Success','Failed') DEFAULT 'Success',
    Notes       TEXT
);

-- ────────────────────────────────────────────
-- 9.2  Stored Procedure ghi log mỗi lần backup
-- ────────────────────────────────────────────
DELIMITER $$

CREATE PROCEDURE sp_LogBackup(
    IN p_Type      ENUM('FULL','INCREMENTAL','DIFFERENTIAL'),
    IN p_BackedBy  VARCHAR(50),
    IN p_FilePath  VARCHAR(255),
    IN p_Status    ENUM('Success','Failed'),
    IN p_Notes     TEXT
)
BEGIN
    INSERT INTO BackupLog (BackupType, BackedUpBy, FilePath, Status, Notes)
    VALUES (p_Type, p_BackedBy, p_FilePath, p_Status, p_Notes);
    SELECT CONCAT('[BackupLog] Recorded: ', p_Type, ' — ', p_Status) AS Message;
END$$

DELIMITER ;

-- Ví dụ gọi thủ công sau khi chạy mysqldump:
-- CALL sp_LogBackup('FULL','admin','D:/backup/sales_full_20250501.sql','Success','Weekly full backup');

-- ────────────────────────────────────────────
-- 9.3  Bảng AuditLog — theo dõi thay đổi quan trọng
-- ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS AuditLog (
    AuditID    INT AUTO_INCREMENT PRIMARY KEY,
    TableName  VARCHAR(50),
    Action     ENUM('INSERT','UPDATE','DELETE'),
    RecordID   INT,
    ChangedBy  VARCHAR(50) DEFAULT (USER()),
    ChangedAt  DATETIME    DEFAULT CURRENT_TIMESTAMP,
    OldData    TEXT,
    NewData    TEXT
);

-- ────────────────────────────────────────────
-- 9.4  Triggers ghi AuditLog cho bảng Orders
-- ────────────────────────────────────────────
DELIMITER $$

CREATE TRIGGER trg_AuditOrders_Update
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF OLD.Status != NEW.Status THEN
        INSERT INTO AuditLog (TableName, Action, RecordID, OldData, NewData)
        VALUES (
            'Orders', 'UPDATE', NEW.OrderID,
            CONCAT('Status=', OLD.Status),
            CONCAT('Status=', NEW.Status)
        );
    END IF;
END$$

CREATE TRIGGER trg_AuditOrders_Delete
BEFORE DELETE ON Orders
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (TableName, Action, RecordID, OldData)
    VALUES (
        'Orders', 'DELETE', OLD.OrderID,
        CONCAT('CustomerID=', OLD.CustomerID, ', Status=', OLD.Status)
    );
END$$

DELIMITER ;

-- ────────────────────────────────────────────
-- 9.5  Lệnh mysqldump (chạy ngoài terminal, không trong Workbench)
-- ────────────────────────────────────────────
/*
  === FULL BACKUP ===
  mysqldump -u root -p --single-transaction --routines --triggers \
    SalesManagement > D:/backup/sales_full_20250501.sql

  === RESTORE ===
  mysql -u root -p SalesManagement < D:/backup/sales_full_20250501.sql

  === BACKUP CHỈ SCHEMA (không có data) ===
  mysqldump -u root -p --no-data SalesManagement > D:/backup/sales_schema.sql

  === BACKUP CHỈ DATA (không có schema) ===
  mysqldump -u root -p --no-create-info SalesManagement > D:/backup/sales_data.sql
*/


-- ============================================================
-- SECTION 10: QUERY OPTIMIZATION
-- ============================================================

-- ────────────────────────────────────────────
-- 10.1  EXPLAIN — kiểm tra execution plan
-- ────────────────────────────────────────────

-- Trước khi có index (dùng EXPLAIN để so sánh)
EXPLAIN SELECT * FROM Customers WHERE CustomerName LIKE '%Nguyen%';
EXPLAIN SELECT * FROM Orders WHERE Status = 'Pending';
EXPLAIN SELECT * FROM Orders WHERE CustomerID = 1;

-- ────────────────────────────────────────────
-- 10.2  Composite Index cho query phổ biến
-- ────────────────────────────────────────────

-- Query hay dùng: lọc đơn hàng theo ngày + trạng thái
CREATE INDEX IF NOT EXISTS idx_order_date_status
    ON Orders(OrderDate, Status);

-- Query hay dùng: lấy chi tiết đơn hàng theo OrderID + ProductID
CREATE INDEX IF NOT EXISTS idx_detail_order_product
    ON OrderDetails(OrderID, ProductID);

-- ────────────────────────────────────────────
-- 10.3  Query được tối ưu hoá (tránh SELECT *)
-- ────────────────────────────────────────────

-- ❌ Không tối ưu
-- SELECT * FROM Orders o, Customers c WHERE o.CustomerID = c.CustomerID;

-- ✅ Tối ưu: chỉ SELECT cột cần thiết + dùng JOIN rõ ràng
SELECT
    o.OrderID,
    o.OrderDate,
    o.Status,
    c.CustomerName,
    c.PhoneNumber
FROM Orders o
INNER JOIN Customers c ON o.CustomerID = c.CustomerID
WHERE o.Status = 'Pending'
  AND o.OrderDate >= DATE_SUB(CURDATE(), INTERVAL 30 DAY);

-- ────────────────────────────────────────────
-- 10.4  Stored Procedure tối ưu cho báo cáo lớn
--       (dùng biến thay vì subquery lồng nhau)
-- ────────────────────────────────────────────
DELIMITER $$

CREATE PROCEDURE sp_OptimizedMonthlySales(IN p_Year INT, IN p_Month INT)
BEGIN
    SELECT
        p.ProductName,
        SUM(od.Quantity)                AS TotalQty,
        SUM(od.Quantity * od.SalePrice) AS Revenue,
        COUNT(DISTINCT o.OrderID)       AS OrderCount
    FROM OrderDetails od
    INNER JOIN Orders   o ON od.OrderID   = o.OrderID
    INNER JOIN Products p ON od.ProductID = p.ProductID
    WHERE
        YEAR(o.OrderDate)  = p_Year
        AND MONTH(o.OrderDate) = p_Month
        AND o.Status != 'Cancelled'
    GROUP BY p.ProductID, p.ProductName
    ORDER BY Revenue DESC;
END$$

DELIMITER ;

-- Gọi: CALL sp_OptimizedMonthlySales(2025, 3);

-- ────────────────────────────────────────────
-- 10.5  Cấu hình MySQL tăng hiệu năng (gợi ý)
-- ────────────────────────────────────────────
/*
  Thêm vào file my.ini (Windows) hoặc my.cnf (Linux/Mac):

  [mysqld]
  # Tăng buffer pool InnoDB (đặt ~50-70% RAM)
  innodb_buffer_pool_size = 512M

  # Cache query (MySQL 5.x)
  query_cache_type = 1
  query_cache_size = 64M

  # Tăng kết nối tối đa
  max_connections = 200

  # Slow query log — ghi lại query chạy > 1 giây
  slow_query_log = 1
  slow_query_log_file = /var/log/mysql/slow.log
  long_query_time = 1
*/

-- ────────────────────────────────────────────
-- 10.6  Kiểm tra index đang dùng
-- ────────────────────────────────────────────
SHOW INDEX FROM Customers;
SHOW INDEX FROM Products;
SHOW INDEX FROM Orders;
SHOW INDEX FROM OrderDetails;
