--==============================================================================
-- SCRIPT TẠO DATABASE VÀ STORED PROCEDURE HOÀN CHỈNH CHO STOREX
--==============================================================================
USE master;
GO

-- Đặt tên DB mới để tránh xung đột với các bản cũ
IF DB_ID('StoreX_PlainTextDB') IS NOT NULL
BEGIN
    ALTER DATABASE StoreX_PlainTextDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE StoreX_PlainTextDB;
    PRINT '>> Database "StoreX_PlainTextDB" has been dropped.';
END
GO

CREATE DATABASE StoreX_PlainTextDB;
GO
USE StoreX_PlainTextDB;
GO
PRINT '>> Database "StoreX_PlainTextDB" has been created and selected.';
GO

--==============================================================================
-- PHẦN 2: TẠO CÁC BẢNG (ĐÃ SỬA ĐỔI)
--==============================================================================

CREATE TABLE Roles (
    RoleID INT PRIMARY KEY IDENTITY(1,1),
    RoleName NVARCHAR(50) NOT NULL UNIQUE
);
PRINT '>> Table "Roles" created.';

-- MODIFIED: Tách FullName thành FirstName và LastName, thêm HireDate
CREATE TABLE Employees (
    EmployeeID INT PRIMARY KEY IDENTITY(1,1),
    EmployeeCode NVARCHAR(20) NOT NULL UNIQUE,
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    HireDate DATE NOT NULL,
    IsActive BIT NOT NULL DEFAULT 1
);
PRINT '>> Table "Employees" created.';

CREATE TABLE UserAccounts (
    UserID INT PRIMARY KEY IDENTITY(1,1),
    EmployeeID INT NOT NULL UNIQUE,
    Username NVARCHAR(50) NOT NULL UNIQUE,
    PasswordText NVARCHAR(50) NOT NULL,
    RoleID INT NOT NULL,
    MustChangePassword BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_UserAccounts_Employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID) ON DELETE CASCADE,
    CONSTRAINT FK_UserAccounts_Roles FOREIGN KEY (RoleID) REFERENCES Roles(RoleID)
);
PRINT '>> Table "UserAccounts" created.';

-- MODIFIED: Thêm CostPrice để tính lợi nhuận
CREATE TABLE Products (
    ProductID INT PRIMARY KEY IDENTITY(1,1),
    ProductCode NVARCHAR(20) NOT NULL UNIQUE,
    ProductName NVARCHAR(200) NOT NULL,
    CostPrice DECIMAL(18, 2) NOT NULL DEFAULT 0, -- NEW
    SellingPrice DECIMAL(18, 2) NOT NULL,
    InventoryQuantity INT NOT NULL DEFAULT 0,
    IsActive BIT NOT NULL DEFAULT 1
);
PRINT '>> Table "Products" created.';

-- MODIFIED: Thêm PhoneNumber, Email, Address
CREATE TABLE Customers (
    CustomerID INT PRIMARY KEY IDENTITY(1,1),
    CustomerCode NVARCHAR(20) NOT NULL UNIQUE,
    FullName NVARCHAR(100) NOT NULL,
    PhoneNumber VARCHAR(20) NULL,
    Email NVARCHAR(100) NULL, -- NEW
    Address NVARCHAR(255) NULL -- NEW
);
PRINT '>> Table "Customers" created.';

-- MODIFIED: Thêm TotalProfit
CREATE TABLE SalesOrders (
    OrderID INT PRIMARY KEY IDENTITY(1,1),
    OrderDate DATETIME NOT NULL DEFAULT GETDATE(),
    CustomerID INT NOT NULL,
    EmployeeID INT NOT NULL,
    TotalAmount DECIMAL(18, 2) NOT NULL DEFAULT 0,
    TotalProfit DECIMAL(18, 2) NOT NULL DEFAULT 0, -- NEW
    CONSTRAINT FK_SalesOrders_Customers FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    CONSTRAINT FK_SalesOrders_Employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
);
PRINT '>> Table "SalesOrders" created.';

CREATE TABLE OrderDetails (
    OrderDetailID INT PRIMARY KEY IDENTITY(1,1),
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(18, 2) NOT NULL, -- Giá bán tại thời điểm mua
    UnitCost DECIMAL(18, 2) NOT NULL, -- Giá vốn tại thời điểm mua
    CONSTRAINT FK_OrderDetails_SalesOrders FOREIGN KEY (OrderID) REFERENCES SalesOrders(OrderID) ON DELETE CASCADE,
    CONSTRAINT FK_OrderDetails_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);
PRINT '>> Table "OrderDetails" created.';

-- NEW: Bảng lịch sử nhập kho
CREATE TABLE StockImportHistory (
    ImportID INT PRIMARY KEY IDENTITY(1,1),
    ProductID INT NOT NULL,
    QuantityImported INT NOT NULL,
    ImportDate DATETIME NOT NULL DEFAULT GETDATE(),
    EmployeeID INT NOT NULL,
    CONSTRAINT FK_StockImportHistory_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID),
    CONSTRAINT FK_StockImportHistory_Employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
);
PRINT '>> Table "StockImportHistory" created.';
GO

--==============================================================================
-- PHẦN 3: TẠO TYPE CHO TABLE-VALUED PARAMETER
--==============================================================================

CREATE TYPE dbo.ProductListType AS TABLE (
    ProductID INT,
    Quantity INT
);
GO
PRINT '>> Type "dbo.ProductListType" created.';
GO

--==============================================================================
-- PHẦN 4: CHÈN DỮ LIỆU MẪU
--==============================================================================

INSERT INTO Roles (RoleName) VALUES ('Admin'), ('Sales'), ('Warehouse');
GO
INSERT INTO Employees (EmployeeCode, FirstName, LastName, HireDate) VALUES 
('EMP01', N'System', N'Administrator', GETDATE()), 
('EMP02', N'Bán', N'Hàng', GETDATE()), 
('EMP03', N'Thủ', N'Kho', GETDATE());
GO
INSERT INTO UserAccounts (EmployeeID, Username, PasswordText, RoleID, MustChangePassword) VALUES
(1, 'admin', '123', 1, 0),
(2, 'sales', '123', 2, 0),
(3, 'warehouse', '123', 3, 1);
GO
INSERT INTO Products (ProductCode, ProductName, CostPrice, SellingPrice, InventoryQuantity, IsActive) VALUES
('P001', N'Laptop Dell XPS 13', 25000000, 30000000, 20, 1),
('P002', N'Bàn phím cơ Keychron K2', 2000000, 2500000, 50, 1),
('P003', N'Chuột Logitech MX Master 3', 1800000, 2200000, 100, 1),
('P004', N'Màn hình LG 27-inch 4K', 8000000, 9500000, 30, 1);
GO
INSERT INTO Customers (CustomerCode, FullName, PhoneNumber, Email, Address) VALUES
('CUS01', N'Nguyễn Văn An', '0909111222', 'an.nguyen@email.com', N'123 Đường ABC, Quận 1, TP.HCM'),
('CUS02', N'Công ty TNHH ABC', '02838123456', 'contact@abc.com', N'456 Đường XYZ, Quận 3, TP.HCM');
GO
PRINT '>> Sample data has been inserted.';
GO


--==============================================================================
-- PHẦN 5: TẠO STORED PROCEDURES
--==============================================================================

-- User & Login
CREATE PROCEDURE sp_UserLogin
    @Username NVARCHAR(50),
    @Password NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 
        u.UserID,
        e.FirstName + ' ' + e.LastName AS FullName,
        r.RoleName,
        u.MustChangePassword,
        e.EmployeeID
    FROM UserAccounts u
    JOIN Employees e ON u.EmployeeID = e.EmployeeID
    JOIN Roles r ON u.RoleID = r.RoleID
    WHERE u.Username = @Username AND u.PasswordText = @Password AND e.IsActive = 1;
END;
GO
PRINT '>> SP "sp_UserLogin" created.';

CREATE PROCEDURE sp_ChangeUserPassword
    @UserID INT,
    @OldPassword NVARCHAR(50),
    @NewPassword NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM UserAccounts WHERE UserID = @UserID AND PasswordText = @OldPassword)
    BEGIN
        UPDATE UserAccounts
        SET PasswordText = @NewPassword, MustChangePassword = 0
        WHERE UserID = @UserID;
        SELECT 1; -- Success
    END
    ELSE
    BEGIN
        SELECT 0; -- Failure (old password incorrect)
    END
END;
GO
PRINT '>> SP "sp_ChangeUserPassword" created.';

-- Product Management
CREATE PROCEDURE sp_GetProducts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProductID, ProductCode, ProductName, CostPrice, SellingPrice, InventoryQuantity, IsActive 
    FROM Products;
END;
GO
PRINT '>> SP "sp_GetProducts" created.';

CREATE PROCEDURE sp_AddProduct
    @ProductCode NVARCHAR(20),
    @ProductName NVARCHAR(200),
    @SellingPrice DECIMAL(18, 2),
    @InventoryQuantity INT,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Products (ProductCode, ProductName, CostPrice, SellingPrice, InventoryQuantity, IsActive)
    VALUES (@ProductCode, @ProductName, 0, @SellingPrice, @InventoryQuantity, @IsActive);
END;
GO
PRINT '>> SP "sp_AddProduct" created.';

CREATE PROCEDURE sp_UpdateProduct
    @ProductID INT,
    @ProductCode NVARCHAR(20),
    @ProductName NVARCHAR(200),
    @SellingPrice DECIMAL(18, 2),
    @InventoryQuantity INT,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Products
    SET ProductCode = @ProductCode,
        ProductName = @ProductName,
        SellingPrice = @SellingPrice,
        InventoryQuantity = @InventoryQuantity,
        IsActive = @IsActive
    WHERE ProductID = @ProductID;
END;
GO
PRINT '>> SP "sp_UpdateProduct" created.';

CREATE PROCEDURE sp_DeleteProduct
    @ProductID INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Products SET IsActive = 0 WHERE ProductID = @ProductID;
END;
GO
PRINT '>> SP "sp_DeleteProduct" created.';

CREATE PROCEDURE sp_GetProductsForComboBox
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 
        ProductID,
        ProductName + ' (Stock: ' + CAST(InventoryQuantity AS NVARCHAR(10)) + ')' as DisplayName 
    FROM Products 
    WHERE IsActive = 1 AND InventoryQuantity > 0;
END;
GO
PRINT '>> SP "sp_GetProductsForComboBox" created.';

CREATE PROCEDURE sp_GetProductDetails
    @ProductID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SellingPrice, InventoryQuantity FROM Products WHERE ProductID = @ProductID;
END;
GO
PRINT '>> SP "sp_GetProductDetails" created.';

-- Customer Management
CREATE PROCEDURE sp_GetCustomers
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CustomerID, CustomerCode, FullName, PhoneNumber, Email, Address FROM Customers;
END;
GO
PRINT '>> SP "sp_GetCustomers" created.';

CREATE PROCEDURE sp_AddCustomer
    @CustomerCode NVARCHAR(20),
    @FullName NVARCHAR(100),
    @PhoneNumber VARCHAR(20),
    @Email NVARCHAR(100),
    @Address NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Customers (CustomerCode, FullName, PhoneNumber, Email, Address)
    VALUES (@CustomerCode, @FullName, @PhoneNumber, @Email, @Address);
END;
GO
PRINT '>> SP "sp_AddCustomer" created.';

CREATE PROCEDURE sp_UpdateCustomer
    @CustomerID INT,
    @CustomerCode NVARCHAR(20),
    @FullName NVARCHAR(100),
    @PhoneNumber VARCHAR(20),
    @Email NVARCHAR(100),
    @Address NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Customers
    SET CustomerCode = @CustomerCode,
        FullName = @FullName,
        PhoneNumber = @PhoneNumber,
        Email = @Email,
        Address = @Address
    WHERE CustomerID = @CustomerID;
END;
GO
PRINT '>> SP "sp_UpdateCustomer" created.';

CREATE PROCEDURE sp_GetCustomersForComboBox
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CustomerID, FullName + ' (' + CustomerCode + ')' AS DisplayName FROM Customers;
END;
GO
PRINT '>> SP "sp_GetCustomersForComboBox" created.';

-- Employee Management
CREATE PROCEDURE sp_GetEmployeesWithAccounts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        e.EmployeeID, e.EmployeeCode, e.FirstName, e.LastName, e.HireDate, e.IsActive,
        u.UserID, u.Username, u.RoleID, r.RoleName
    FROM Employees e
    LEFT JOIN UserAccounts u ON e.EmployeeID = u.EmployeeID
    LEFT JOIN Roles r ON u.RoleID = r.RoleID
    ORDER BY e.EmployeeID;
END;
GO
PRINT '>> SP "sp_GetEmployeesWithAccounts" created.';

CREATE PROCEDURE sp_AddEmployee
    @EmployeeCode NVARCHAR(20),
    @FirstName NVARCHAR(50),
    @LastName NVARCHAR(50),
    @HireDate DATE,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Employees (EmployeeCode, FirstName, LastName, HireDate, IsActive)
    VALUES (@EmployeeCode, @FirstName, @LastName, @HireDate, @IsActive);
    SELECT SCOPE_IDENTITY(); -- Return new EmployeeID
END;
GO
PRINT '>> SP "sp_AddEmployee" created.';

CREATE PROCEDURE sp_UpdateEmployee
    @EmployeeID INT,
    @EmployeeCode NVARCHAR(20),
    @FirstName NVARCHAR(50),
    @LastName NVARCHAR(50),
    @HireDate DATE,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Employees
    SET EmployeeCode = @EmployeeCode,
        FirstName = @FirstName,
        LastName = @LastName,
        HireDate = @HireDate,
        IsActive = @IsActive
    WHERE EmployeeID = @EmployeeID;
END;
GO
PRINT '>> SP "sp_UpdateEmployee" created.';

CREATE PROCEDURE sp_CreateUserAccount
    @EmployeeID INT,
    @Username NVARCHAR(50),
    @Password NVARCHAR(50),
    @RoleID INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS(SELECT 1 FROM UserAccounts WHERE EmployeeID = @EmployeeID)
    BEGIN
        RAISERROR('This employee already has an account.', 16, 1);
        RETURN;
    END
    IF EXISTS(SELECT 1 FROM UserAccounts WHERE Username = @Username)
    BEGIN
        RAISERROR('This username is already taken.', 16, 1);
        RETURN;
    END

    INSERT INTO UserAccounts(EmployeeID, Username, PasswordText, RoleID, MustChangePassword)
    VALUES (@EmployeeID, @Username, @Password, @RoleID, 1);
END;
GO
PRINT '>> SP "sp_CreateUserAccount" created.';

CREATE PROCEDURE sp_GetRoles
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RoleID, RoleName FROM Roles;
END;
GO
PRINT '>> SP "sp_GetRoles" created.';


-- Sales
CREATE PROCEDURE sp_CreateSale
    @CustomerID INT,
    @EmployeeID INT,
    @Products dbo.ProductListType READONLY
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        DECLARE @NewOrderID INT;
        DECLARE @TotalAmount DECIMAL(18, 2) = 0;
        DECLARE @TotalProfit DECIMAL(18, 2) = 0;

        INSERT INTO SalesOrders (CustomerID, EmployeeID, TotalAmount, TotalProfit)
        VALUES (@CustomerID, @EmployeeID, 0, 0);
        SET @NewOrderID = SCOPE_IDENTITY();

        -- Check stock before proceeding
        IF EXISTS (
            SELECT 1
            FROM @Products pl
            JOIN Products p ON pl.ProductID = p.ProductID
            WHERE p.InventoryQuantity < pl.Quantity
        )
        BEGIN
            RAISERROR ('Not enough stock for one or more products.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Insert details and update stock
        INSERT INTO OrderDetails (OrderID, ProductID, Quantity, UnitPrice, UnitCost)
        SELECT 
            @NewOrderID,
            p.ProductID,
            pl.Quantity,
            p.SellingPrice,
            p.CostPrice
        FROM @Products pl
        JOIN Products p ON pl.ProductID = p.ProductID;

        UPDATE p
        SET p.InventoryQuantity = p.InventoryQuantity - pl.Quantity
        FROM Products p
        JOIN @Products pl ON p.ProductID = pl.ProductID;
        
        -- Calculate totals
        SELECT 
            @TotalAmount = SUM(od.Quantity * od.UnitPrice),
            @TotalProfit = SUM(od.Quantity * (od.UnitPrice - od.UnitCost))
        FROM OrderDetails od
        WHERE od.OrderID = @NewOrderID;

        -- Update the main order with correct totals
        UPDATE SalesOrders
        SET TotalAmount = @TotalAmount, TotalProfit = @TotalProfit
        WHERE OrderID = @NewOrderID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        -- Re-throw the error
        THROW;
    END CATCH
END;
GO
PRINT '>> SP "sp_CreateSale" created.';


-- Reports
CREATE PROCEDURE sp_Report_SalesByProduct
    @StartDate DATE,
    @EndDate DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        p.ProductCode,
        p.ProductName,
        SUM(od.Quantity) AS TotalQuantitySold,
        SUM(od.Quantity * od.UnitPrice) AS TotalRevenue,
        SUM(od.Quantity * (od.UnitPrice - od.UnitCost)) AS TotalProfit
    FROM OrderDetails od
    JOIN SalesOrders so ON od.OrderID = so.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
    WHERE CAST(so.OrderDate AS DATE) BETWEEN @StartDate AND @EndDate
    GROUP BY p.ProductCode, p.ProductName
    ORDER BY TotalRevenue DESC;
END
GO
PRINT '>> SP "sp_Report_SalesByProduct" created.';

-- NEW SP for Inventory Report
CREATE PROCEDURE sp_Report_Inventory
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 
        ProductCode,
        ProductName,
        InventoryQuantity,
        CostPrice,
        SellingPrice,
        (InventoryQuantity * CostPrice) AS TotalStockValue
    FROM Products
    ORDER BY ProductName;
END
GO
PRINT '>> SP "sp_Report_Inventory" created.';

-- Stock Import
-- NEW SP
CREATE PROCEDURE sp_ImportStock
    @ProductID INT,
    @Quantity INT,
    @EmployeeID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Update product inventory
        UPDATE Products
        SET InventoryQuantity = InventoryQuantity + @Quantity
        WHERE ProductID = @ProductID;

        -- Log the import
        INSERT INTO StockImportHistory (ProductID, QuantityImported, EmployeeID)
        VALUES (@ProductID, @Quantity, @EmployeeID);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
PRINT '>> SP "sp_ImportStock" created.';

-- NEW SP
CREATE PROCEDURE sp_GetStockImportHistory
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 100 -- Giới hạn 100 bản ghi gần nhất
        h.ImportDate,
        p.ProductName,
        h.QuantityImported,
        e.FirstName + ' ' + e.LastName AS EmployeeName
    FROM StockImportHistory h
    JOIN Products p ON h.ProductID = p.ProductID
    JOIN Employees e ON h.EmployeeID = e.EmployeeID
    ORDER BY h.ImportDate DESC;
END;
GO
PRINT '>> SP "sp_GetStockImportHistory" created.';

GO
PRINT '==============================================';
PRINT '>> DATABASE SETUP IS FULLY COMPLETE!        >>';
PRINT '==============================================';
GO

CREATE PROCEDURE sp_GetDashboardStats
AS
BEGIN
    SET NOCOUNT ON;

    -- Result Set 1: Doanh thu hôm nay
    SELECT 
        ISNULL(SUM(TotalAmount), 0) AS TotalRevenueToday
    FROM SalesOrders
    WHERE CAST(OrderDate AS DATE) = CAST(GETDATE() AS DATE);

    -- Result Set 2: Số đơn hàng hôm nay
    SELECT 
        COUNT(OrderID) AS OrdersToday
    FROM SalesOrders
    WHERE CAST(OrderDate AS DATE) = CAST(GETDATE() AS DATE);

    -- Result Set 3: Số lượng sản phẩm sắp hết hàng (tồn kho < 10)
    SELECT 
        COUNT(ProductID) AS LowStockProducts
    FROM Products
    WHERE InventoryQuantity < 10 AND IsActive = 1;

END
GO

PRINT '>> SP "sp_GetDashboardStats" created.';
GO

ALTER PROCEDURE sp_DeleteProduct
    @ProductID INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra xem sản phẩm đã có trong bất kỳ đơn hàng nào chưa
    IF EXISTS (SELECT 1 FROM OrderDetails WHERE ProductID = @ProductID)
    BEGIN
        -- Nếu đã tồn tại, trả về một thông báo lỗi
        RAISERROR ('Cannot deactivate a product that has been sold. Consider setting its stock to 0 instead.', 16, 1);
        RETURN;
    END

    -- Nếu chưa từng được bán, tiến hành deactivate
    UPDATE Products 
    SET IsActive = 0 
    WHERE ProductID = @ProductID;
END;
GO

PRINT '>> SP "sp_DeleteProduct" has been updated with sales check.';
GO