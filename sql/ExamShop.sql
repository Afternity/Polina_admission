/*
    Учебная база по презентации SQL_Server3_1.pdf.
    Разделы и примеры идут в порядке слайдов: от создания БД и таблиц
    до функций, процедур и триггеров.
    Имя ExamShop оставлено для этого проекта; в слайде 7 база названа shop.
    Скрипт рассчитан на повторный запуск и пересоздаёт объекты только в ExamShop.
*/

-- Слайды 1 и 6. Создание базы и пакетное выполнение команд.
IF DB_ID(N'ExamShop') IS NULL
BEGIN
    CREATE DATABASE ExamShop;
END;
GO

USE ExamShop;
GO

-- Подготовка к повторному запуску: удаляем объекты предыдущего запуска.
IF OBJECT_ID(N'dbo.tr_Products_InsertMessage', N'TR') IS NOT NULL
    DROP TRIGGER dbo.tr_Products_InsertMessage;
IF OBJECT_ID(N'dbo.tr_Products_IncreasePrice', N'TR') IS NOT NULL
    DROP TRIGGER dbo.tr_Products_IncreasePrice;
IF OBJECT_ID(N'dbo.GetAvgPrice', N'P') IS NOT NULL
    DROP PROCEDURE dbo.GetAvgPrice;
IF OBJECT_ID(N'dbo.GetPriceStats', N'P') IS NOT NULL
    DROP PROCEDURE dbo.GetPriceStats;
IF OBJECT_ID(N'dbo.proc_p1', N'P') IS NOT NULL
    DROP PROCEDURE dbo.proc_p1;
IF OBJECT_ID(N'dbo.AddProduct', N'P') IS NOT NULL
    DROP PROCEDURE dbo.AddProduct;
IF OBJECT_ID(N'dbo.ProductSummary', N'P') IS NOT NULL
    DROP PROCEDURE dbo.ProductSummary;
IF OBJECT_ID(N'dbo.OrdersProductsCustomers', N'V') IS NOT NULL
    DROP VIEW dbo.OrdersProductsCustomers;
GO

DROP TABLE IF EXISTS dbo.ProductSummary;
DROP TABLE IF EXISTS dbo.CustomersDraftRenamed;
DROP TABLE IF EXISTS dbo.CustomersDraft;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Customers;
GO

-- Слайд 2. Первоначальный вариант таблицы, переименование и удаление.
-- Используется отдельная демонстрационная таблица, чтобы сохранить Customers.
CREATE TABLE dbo.CustomersDraft
(
    Id int,
    Age int,
    FirstName nvarchar(20),
    LastName nvarchar(20),
    Email varchar(30),
    Phone varchar(20)
);
GO

EXEC sys.sp_rename N'dbo.CustomersDraft', N'CustomersDraftRenamed';
DROP TABLE IF EXISTS dbo.CustomersDraftRenamed;
DROP TABLE IF EXISTS dbo.CustomersDraft;
GO

-- Слайд 3. Основная таблица Customers и свойства её столбцов.
CREATE TABLE dbo.Customers
(
    Id int IDENTITY(1,1) CONSTRAINT PK_Customers PRIMARY KEY,
    Age int CONSTRAINT DF_Customers_Age DEFAULT 18,
    FirstName nvarchar(20) NOT NULL,
    LastName nvarchar(20) NOT NULL,
    Email varchar(30) CONSTRAINT UQ_Customers_Email UNIQUE,
    Phone varchar(20) CONSTRAINT UQ_Customers_Phone UNIQUE
);
GO

-- Слайды 4 и 5. Добавление, изменение и удаление столбца; ограничение CHECK.
ALTER TABLE dbo.Customers
    ADD Address nvarchar(50) NOT NULL;
GO

ALTER TABLE dbo.Customers
    ALTER COLUMN Address nvarchar(150) NOT NULL;
GO

ALTER TABLE dbo.Customers
    DROP COLUMN Address;
GO

ALTER TABLE dbo.Customers WITH CHECK
    ADD CONSTRAINT CK_Customers_Age CHECK (Age >= 18);
GO

-- Слайды 7-9. Таблицы магазина: Customers, Products и Orders.
CREATE TABLE dbo.Products
(
    Id int IDENTITY(1,1) CONSTRAINT PK_Products PRIMARY KEY,
    ProductName nvarchar(30) NOT NULL,
    Manufacturer nvarchar(20) NOT NULL,
    ProductCount int NOT NULL
        CONSTRAINT DF_Products_ProductCount DEFAULT 0,
    Price money NOT NULL
);
GO

CREATE TABLE dbo.Orders
(
    Id int IDENTITY(1,1) CONSTRAINT PK_Orders PRIMARY KEY,
    ProductId int NOT NULL,
    CustomerId int NOT NULL,
    CreatedAt date NOT NULL,
    ProductCount int NOT NULL CONSTRAINT DF_Orders_ProductCount DEFAULT 1,
    Price money NOT NULL,
    CONSTRAINT FK_Orders_Products
        FOREIGN KEY (ProductId) REFERENCES dbo.Products(Id) ON DELETE CASCADE,
    CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(Id) ON DELETE CASCADE
);
GO

-- Слайд 10. Добавление товаров: одиночная вставка, список столбцов и несколько строк.
INSERT INTO dbo.Products (ProductName, Manufacturer, ProductCount, Price)
VALUES (N'iPhone 6s', N'Apple', 5, 20000);

INSERT INTO dbo.Products (ProductName, Price, Manufacturer)
VALUES (N'iPhone 7', 30000, N'Apple');

INSERT INTO dbo.Products (ProductName, Manufacturer, ProductCount, Price)
VALUES
    (N'iPhone 6', N'Apple', 3, 30000),
    (N'Galaxy S9', N'Samsung', 2, 46000),
    (N'Galaxy S10', N'Samsung', 1, 50000);
GO

-- Демонстрационные покупатели и заказы нужны для примеров JOIN и подзапросов.
INSERT INTO dbo.Customers (Age, FirstName, LastName, Email, Phone)
VALUES
    (22, N'Анна', N'Гутман', 'anna@example.test', '+7-900-100-10-10'),
    (24, N'Полина', N'Титова', 'polina@example.test', '+7-900-200-20-20'),
    (19, N'Илья', N'Соколов', 'ilya@example.test', '+7-900-300-30-30');

INSERT INTO dbo.Orders (ProductId, CustomerId, CreatedAt, ProductCount, Price)
VALUES
    (1, 1, DATEADD(day, -12, CONVERT(date, GETDATE())), 1, 20000),
    (2, 1, DATEADD(day, -8, CONVERT(date, GETDATE())), 1, 30000),
    (3, 2, DATEADD(day, -3, CONVERT(date, GETDATE())), 2, 30000);
GO

-- Слайды 11-13. SELECT, вычисляемые столбцы, DISTINCT и сортировка.
SELECT *
FROM dbo.Products;

SELECT ProductName + N' (' + Manufacturer + N')' AS ModelName,
       Price
FROM dbo.Products;

SELECT ProductName + N' (' + Manufacturer + N')' AS ModelName,
       Price,
       Price * ProductCount AS TotalSum
FROM dbo.Products;

SELECT DISTINCT Manufacturer
FROM dbo.Products;

-- Слайд 12. SELECT INTO создаёт новую таблицу из результата запроса.
SELECT ProductName + N' (' + Manufacturer + N')' AS ModelName,
       Price
INTO dbo.ProductSummary
FROM dbo.Products;

SELECT *
FROM dbo.ProductSummary;

-- Слайд 13. Сортировка по столбцу, выражению и нескольким столбцам.
SELECT *
FROM dbo.Products
ORDER BY ProductName;

SELECT ProductName,
       ProductCount * Price AS TotalSum
FROM dbo.Products
ORDER BY TotalSum;

SELECT ProductName,
       Price,
       Manufacturer
FROM dbo.Products
ORDER BY Manufacturer,
         Price DESC;
GO

-- Слайды 14-17. TOP, OFFSET/FETCH и условия фильтрации.
SELECT TOP (75) PERCENT ProductName
FROM dbo.Products;

SELECT TOP (3) ProductName
FROM dbo.Products;

SELECT *
FROM dbo.Products
ORDER BY Id
OFFSET 2 ROWS;

SELECT *
FROM dbo.Products
ORDER BY Id
OFFSET 2 ROWS FETCH NEXT 3 ROWS ONLY;

SELECT *
FROM dbo.Products
WHERE (Manufacturer = N'Samsung' OR Price > 30000)
  AND ProductCount > 2;

SELECT *
FROM dbo.Products
WHERE ProductCount IS NOT NULL;

SELECT *
FROM dbo.Products
WHERE Manufacturer IN (N'Samsung', N'Apple', N'Huawei');

SELECT *
FROM dbo.Products
WHERE Manufacturer NOT IN (N'Samsung', N'Xiaomi', N'Huawei');

SELECT *
FROM dbo.Products
WHERE Price BETWEEN 20000 AND 40000;

SELECT *
FROM dbo.Products
WHERE ProductName LIKE N'iPhone [6-8]%';
GO

-- Слайды 18-19. UPDATE и DELETE.
UPDATE dbo.Products
SET Price = Price + 5000;

DELETE FROM dbo.Products
WHERE Id = 9;

DELETE FROM dbo.Products
WHERE Manufacturer = N'Samsung'
  AND Price < 15000;
GO

-- Слайды 20-22. Агрегатные функции, подзапросы и EXISTS.
SELECT AVG(Price) AS AverageApplePrice
FROM dbo.Products
WHERE Manufacturer = N'Apple';

SELECT COUNT(*) AS ProductRows
FROM dbo.Products;

SELECT COUNT(Manufacturer) AS ProductsWithManufacturer
FROM dbo.Products;

SELECT MAX(Price) AS MaximumPrice
FROM dbo.Products;

SELECT AVG(DISTINCT ProductCount) AS AverageDistinctProductCount
FROM dbo.Products;

SELECT *
FROM dbo.Products
WHERE Price = (SELECT MIN(Price) FROM dbo.Products);

SELECT *
FROM dbo.Products
WHERE Price > (SELECT AVG(Price) FROM dbo.Products);

SELECT CreatedAt,
       Price,
       (SELECT ProductName
        FROM dbo.Products
        WHERE Products.Id = Orders.ProductId) AS Product
FROM dbo.Orders;

SELECT *
FROM dbo.Customers
WHERE EXISTS
(
    SELECT 1
    FROM dbo.Orders
    WHERE Orders.CustomerId = Customers.Id
);
GO

-- Слайды 23-25. Внутреннее и внешнее соединения.
SELECT Orders.CreatedAt,
       Orders.ProductCount,
       Products.ProductName
FROM dbo.Orders
INNER JOIN dbo.Products
    ON Products.Id = Orders.ProductId;

SELECT Orders.CreatedAt,
       Customers.FirstName,
       Products.ProductName
FROM dbo.Orders
INNER JOIN dbo.Products
    ON Products.Id = Orders.ProductId
INNER JOIN dbo.Customers
    ON Customers.Id = Orders.CustomerId;

SELECT Customers.FirstName,
       Orders.CreatedAt
FROM dbo.Customers
FULL OUTER JOIN dbo.Orders
    ON Orders.CustomerId = Customers.Id;
GO

-- Слайд 26. В презентации приведены описания GETDATE, DAY, MONTH и YEAR.
-- Примеры этих функций находятся на слайде 31.

-- Слайды 27-28. LEFT JOIN и RIGHT JOIN.
SELECT Customers.FirstName,
       Orders.CreatedAt,
       Products.ProductName
FROM dbo.Customers
LEFT JOIN dbo.Orders
    ON Orders.CustomerId = Customers.Id
LEFT JOIN dbo.Products
    ON Products.Id = Orders.ProductId;

SELECT Customers.FirstName,
       Orders.CreatedAt,
       Products.ProductName
FROM dbo.Orders
RIGHT JOIN dbo.Customers
    ON Customers.Id = Orders.CustomerId
LEFT JOIN dbo.Products
    ON Products.Id = Orders.ProductId;
GO

-- Слайд 29. Функции для работы со строками.
SELECT LEN(N'Apple') AS StringLength,
       CONCAT(N'Tom', N' ', N'Smith') AS FullName,
       REVERSE(N'123456789') AS ReversedText,
       SUBSTRING(N'Galaxy S8 Plus', 8, 2) AS ModelPart;
GO

-- Слайд 30. Функции для работы с числами.
SELECT ROUND(1342.345, 2) AS RoundedNumber,
       ABS(-123) AS AbsoluteValue,
       CEILING(-123.45) AS CeilingValue,
       FLOOR(123.45) AS FloorValue,
       RAND() AS RandomValue,
       COS(1.0472) AS CosineValue,
       SQRT(225) AS SquareRoot;
GO

-- Слайд 31. Функции даты и времени.
SELECT GETDATE() AS CurrentDateTime,
       DAY(GETDATE()) AS CurrentDay,
       MONTH(GETDATE()) AS CurrentMonth,
       YEAR(GETDATE()) AS CurrentYear,
       DATENAME(month, GETDATE()) AS CurrentMonthName;
GO

-- Слайды 32-33. DATEPART, DATEADD и DATEDIFF.
SELECT DATEPART(year, GETDATE()) AS CurrentYear,
       DATEPART(quarter, GETDATE()) AS CurrentQuarter,
       DATEPART(month, GETDATE()) AS CurrentMonthNumber,
       DATEPART(dayofyear, GETDATE()) AS CurrentDayOfYear,
       DATEPART(day, GETDATE()) AS CurrentDay,
       DATEPART(week, GETDATE()) AS CurrentWeek,
       DATEPART(hour, GETDATE()) AS CurrentHour,
       DATEPART(minute, GETDATE()) AS CurrentMinute,
       DATEPART(second, GETDATE()) AS CurrentSecond,
       DATEPART(millisecond, GETDATE()) AS CurrentMillisecond;

SELECT DATEADD(day, 7, GETDATE()) AS DateInAWeek,
       DATEDIFF(day, DATEADD(day, -30, GETDATE()), GETDATE()) AS DaysInPeriod;
GO

-- Слайд 34. Преобразование данных через CONVERT и CAST.
SELECT CONVERT(nvarchar(30), CreatedAt, 3) AS FormattedDate,
       CONVERT(nvarchar(30), Price * ProductCount, 1) AS FormattedTotal
FROM dbo.Orders;

SELECT Id,
       CAST(CreatedAt AS nvarchar(30)) + N'; total: '
           + CAST(Price * ProductCount AS nvarchar(30)) AS OrderDescription
FROM dbo.Orders;
GO
-- Слайды 35-36. CASE и IIF.
SELECT ProductName,
       Manufacturer,
       CASE ProductCount
           WHEN 1 THEN N'Товар заканчивается'
           WHEN 2 THEN N'Мало товара'
           WHEN 3 THEN N'Есть в наличии'
           ELSE N'Много товара'
       END AS EvaluateCount
FROM dbo.Products;

SELECT ProductName,
       Manufacturer,
       IIF(ProductCount > 3, N'Много товара', N'Мало товара') AS StockDescription
FROM dbo.Products;
GO

-- Слайды 37-39. Переменные, присваивание и переменные в SELECT.
DECLARE @name nvarchar(20),
        @age int;

SET @name = N'Bob';
SET @age = 22;

PRINT N'Name: ' + @name;
PRINT N'Age: ' + CONVERT(nvarchar(10), @age);

DECLARE @maxPrice money,
        @minPrice money,
        @difference money,
        @count int;

SET @count = (SELECT SUM(ProductCount) FROM dbo.Orders);

SELECT @minPrice = MIN(Price),
       @maxPrice = MAX(Price)
FROM dbo.Products;

SET @difference = @maxPrice - @minPrice;

PRINT N'Всего продано: ' + STR(@count, 5) + N' товара(ов)';
PRINT N'Разница между максимальной и минимальной ценой: '
      + CONVERT(nvarchar(30), @difference);

SELECT @minPrice AS MinimumPrice,
       @maxPrice AS MaximumPrice,
       @difference AS PriceDifference,
       @count AS SoldProductCount;
GO

-- Слайд 40. IF/ELSE и проверка даты последнего заказа.
DECLARE @lastDate date;

SELECT @lastDate = MAX(CreatedAt)
FROM dbo.Orders;

IF DATEDIFF(day, @lastDate, GETDATE()) > 10
    PRINT N'За последние десять дней не было заказов';
ELSE
    PRINT N'За последние десять дней были заказы';
GO

-- Слайд 41. Цикл WHILE и временная таблица для расчёта накоплений.
DROP TABLE IF EXISTS #Accounts;
CREATE TABLE #Accounts
(
    CreatedAt date NOT NULL,
    Balance money NOT NULL
);

DECLARE @rate float = 0.065,
        @period int = 5,
        @sum money = 10000,
        @date date = CONVERT(date, GETDATE());

WHILE @period > 0
BEGIN
    INSERT INTO #Accounts (CreatedAt, Balance)
    VALUES (@date, @sum);

    SET @period = @period - 1;
    SET @date = DATEADD(year, 1, @date);
    SET @sum = @sum + @sum * @rate;
END;

SELECT *
FROM #Accounts;

DROP TABLE #Accounts;
GO

-- Слайд 42. TRY/CATCH перехватывает ошибку ограничения NOT NULL.
DROP TABLE IF EXISTS #Accounts;
CREATE TABLE #Accounts
(
    FirstName nvarchar(30) NOT NULL,
    Age int NOT NULL
);

BEGIN TRY
    INSERT INTO #Accounts (FirstName, Age)
    VALUES (NULL, NULL);

    PRINT N'Данные успешно добавлены!';
END TRY
BEGIN CATCH
    PRINT N'Ошибка ' + CONVERT(nvarchar(10), ERROR_NUMBER())
          + N': ' + ERROR_MESSAGE();
END CATCH;

DROP TABLE #Accounts;
GO

-- Слайд 43. Представление с данными о заказах, покупателях и товарах.
CREATE OR ALTER VIEW dbo.OrdersProductsCustomers
AS
    SELECT Orders.CreatedAt AS OrderDate,
           Customers.FirstName AS Customer,
           Products.ProductName AS Product
    FROM dbo.Orders
    INNER JOIN dbo.Products
        ON Orders.ProductId = Products.Id
    INNER JOIN dbo.Customers
        ON Orders.CustomerId = Customers.Id;
GO

SELECT *
FROM dbo.OrdersProductsCustomers;
GO

-- Слайд 44. Имя ProductSummary уже использовалось таблицей в SELECT INTO на слайде 12.
-- Удаляем учебную таблицу, чтобы освободить имя для хранимой процедуры.
DROP TABLE dbo.ProductSummary;
GO

-- Слайд 44. Хранимая процедура без параметров.
CREATE OR ALTER PROCEDURE dbo.ProductSummary
AS
BEGIN
    SET NOCOUNT ON;

    SELECT ProductName AS Product,
           Manufacturer,
           Price
    FROM dbo.Products;
END;
GO

EXEC dbo.ProductSummary;
GO

-- Слайды 45-46. Процедура добавления товара и вызов через переменные.
CREATE OR ALTER PROCEDURE dbo.AddProduct
    @name nvarchar(30),
    @manufacturer nvarchar(20),
    @count int,
    @price money
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Products (ProductName, Manufacturer, ProductCount, Price)
    VALUES (@name, @manufacturer, @count, @price);
END;
GO

DECLARE @prodName nvarchar(30) = N'Galaxy S10';
DECLARE @company nvarchar(20) = N'Samsung';
DECLARE @prodCount int = 5;
DECLARE @price money = 45000;

EXEC dbo.AddProduct @prodName, @company, @prodCount, @price;

SELECT *
FROM dbo.Products;
GO

-- Слайд 47. Процедура с входным параметром.
CREATE OR ALTER PROCEDURE dbo.proc_p1
    @manufacturer nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.Products
    WHERE Manufacturer = @manufacturer;
END;
GO

EXEC dbo.proc_p1 N'Apple';
GO

-- Слайд 48. Выходные параметры процедуры.
CREATE OR ALTER PROCEDURE dbo.GetPriceStats
    @minPrice money OUTPUT,
    @maxPrice money OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT @minPrice = MIN(Price),
           @maxPrice = MAX(Price)
    FROM dbo.Products;
END;
GO

DECLARE @minPrice money,
        @maxPrice money;

EXEC dbo.GetPriceStats
    @minPrice OUTPUT,
    @maxPrice OUTPUT;

PRINT N'Минимальная цена: ' + CONVERT(nvarchar(30), @minPrice);
PRINT N'Максимальная цена: ' + CONVERT(nvarchar(30), @maxPrice);
GO

-- Слайд 49. Возвращаемое процедурой значение.
CREATE OR ALTER PROCEDURE dbo.GetAvgPrice
AS
BEGIN
    DECLARE @avgPrice money;

    SELECT @avgPrice = AVG(Price)
    FROM dbo.Products;

    RETURN @avgPrice;
END;
GO

DECLARE @result money;
EXEC @result = dbo.GetAvgPrice;
PRINT @result;
GO

-- Слайды 50-51. Триггеры после вставки.
-- Небольшая адаптация примера со слайда 50: UPDATE работает и при вставке нескольких товаров.
CREATE OR ALTER TRIGGER dbo.tr_Products_IncreasePrice
ON dbo.Products
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE Products
    SET Price = Products.Price * 1.2
    FROM dbo.Products AS Products
    INNER JOIN inserted
        ON inserted.Id = Products.Id;
END;
GO

CREATE OR ALTER TRIGGER dbo.tr_Products_InsertMessage
ON dbo.Products
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    PRINT N'Товар добавлен';
END;
GO

-- Проверка триггеров: этот INSERT увеличит цену на 20% и выведет сообщение.
INSERT INTO dbo.Products (ProductName, Manufacturer, ProductCount, Price)
VALUES (N'iPhone 8', N'Apple', 2, 35000);

SELECT *
FROM dbo.Products
WHERE ProductName = N'iPhone 8';
GO







