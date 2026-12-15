-- Project: Industrial Distribution Sales Performance Analysis
-- Purpose: Create relational database tables
-- Author: Taylor Swinton

USE Industrial_Distribution;
GO

SELECT DB_NAME() AS current_database;

-- Business Purpose: Vendor table stores information about suppliers that provide products to the distribution company
CREATE TABLE dbo.Vendors (
	vendor_ID VARCHAR(10) NOT NULL,
	vendor_name VARCHAR(150) NOT NULL,
	standard_lead_time INT NOT NULL,

	CONSTRAINT PK_Vendors
		PRIMARY KEY (vendor_ID),

	CONSTRAINT CK_Vendors_LeadTime
		CHECK (standard_lead_time >= 0)

);
GO

SELECT * 
FROM dbo.Vendors;

-- Business Purpose: Stores information about distribution locations and their geographic regions

CREATE TABLE dbo.Branches (
	branch_ID VARCHAR(10) NOT NULL,
	branch_name VARCHAR(150) NOT NULL,
	region	VARCHAR(50) NOT NULL,

	CONSTRAINT PK_Branches
		PRIMARY KEY (branch_ID)
);
GO

SELECT * 
FROM dbo.Branches;

-- Business Purpose: Stores product information, pricing, costs, categories, and supplier relationships

CREATE TABLE dbo.Products (
	product_ID	VARCHAR(10) NOT NULL,
	product_name	VARCHAR(150) NOT NULL,
	category	VARCHAR(100) NOT NULL,
	unit_cost	DECIMAL(10,2) NOT NULL,
	unit_price DECIMAL(10,2) NOT NULL,
	vendor_ID	VARCHAR(10) NOT NULL,

	CONSTRAINT PK_Products
		PRIMARY KEY (product_ID),

	CONSTRAINT FK_Products
		FOREIGN KEY (vendor_ID)
		REFERENCES dbo.Vendors(vendor_ID),

	CONSTRAINT CK_Product_UnitCost
		CHECK (unit_cost >= 0),

	CONSTRAINT CK_Product_UnitPrice
		CHECK( unit_price >= 0),
);
GO

SELECT * 
FROM dbo.Products;

-- Business Purpose: Track the quantity of each product available at each branch

CREATE TABLE dbo.Inventory(
	product_ID VARCHAR(10) NOT NULL,
	branch_ID VARCHAR(10) NOT NULL,
	quantity_on_hand INT NOT NULL,
	reorder_point INT NOT NULL,
	safety_stock INT NOT NULL,
	last_updated DATE NOT NULL,

	CONSTRAINT PK_Inventory
		PRIMARY KEY (product_ID, branch_ID),

	CONSTRAINT FK_Inventory_Products
		FOREIGN	KEY (product_ID)
		REFERENCES dbo.Products(product_ID),

	CONSTRAINT FK_Inventory_Branches
		FOREIGN KEY (branch_ID)
		REFERENCES dbo.Branches(branch_ID),

	CONSTRAINT CK_Inventory_Quantity
		CHECK (quantity_on_hand >= 0),

	CONSTRAINT CK_Inventory_ReorderPoint
		CHECK (reorder_point >= 0),

	CONSTRAINT CK_Inventory_SafetyStock
		CHECK (safety_stock >= 0),
);
GO

SELECT * 
FROM dbo.Inventory;

-- Business Purpose: Records sales activity across products and distribution branches

CREATE TABLE dbo.Sales_Transactions(
	transaction_ID VARCHAR(15) NOT NULL,
	product_ID	VARCHAR(10) NOT NULL,
	branch_ID VARCHAR(10) NOT NULL,
	sale_date DATE NOT NULL,
	quantity_sold INT NOT NULL,
	sales_price DECIMAL(10,2),

	CONSTRAINT PK_Sales_Transactions
		PRIMARY KEY (transaction_ID),

	CONSTRAINT FK_Sales_Products
		FOREIGN KEY (product_ID)
		REFERENCES dbo.Products(product_ID),

	CONSTRAINT FK_Sales_Branches
		FOREIGN KEY (branch_ID)
		REFERENCES dbo.Branches(branch_ID),
	
	CONSTRAINT CK_Sales_Quantity
		CHECK (quantity_sold >= 0),

	CONSTRAINT CK_Sales_PRice
		CHECK (sales_price >= 0),
);
GO 

SELECT *
FROM dbo.Sales_Transactions;

-- Business Purpose: Tracks product replenshiment orders, suppliers, delivery dates, and ordered quantities.

CREATE TABLE dbo.Purchase_Orders(
	PO_line_ID VARCHAR(15) NOT NULL,
	PO_ID VARCHAR(15) NOT NULL,
	product_ID VARCHAR(10) NOT NULL,
	branch_ID VARCHAR(10) NOT NULL,
	vendor_ID VARCHAR(10) NOT NULL,
	order_date DATE NOT NULL,
	expected_date DATE NOT NULL,
	actual_date DATE NULL,
	quantity_ordered INT NOT NULL,

	CONSTRAINT PK_Purchase_Orders
		PRIMARY KEY (PO_line_ID),

	CONSTRAINT FK_PO_Products
		FOREIGN KEY (product_ID)
		REFERENCES dbo.Products(product_ID),

	CONSTRAINT FK_PO_Branches
		FOREIGN KEY	(branch_ID)
		REFERENCES dbo.Branches(branch_ID),

	CONSTRAINT	FK_PO_Vendors
		FOREIGN KEY (vendor_ID)
		REFERENCES dbo.Vendors(vendor_ID),

	CONSTRAINT CK_PO_Quantity
		CHECK (quantity_ordered > 0)

);
GO

SELECT *
FROM dbo.Purchase_Orders;
