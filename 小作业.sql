
USE TCPH;
-- 1. 创建 Region 表
CREATE TABLE Region(
    regionkey INT,
    name CHAR(25),
    comment VARCHAR(152),
    CONSTRAINT PK_Region PRIMARY KEY(regionkey)
);
-- 2. 创建 Nation 表
CREATE TABLE Nation (
    nationkey INT,
    name CHAR(25),
    regionkey INT,
    comment VARCHAR(152),
    CONSTRAINT PK_Nation PRIMARY KEY(nationkey),
    CONSTRAINT FK_Nation FOREIGN KEY(regionkey) REFERENCES region(regionkey)
);
-- 3. 创建 Supplier 表
CREATE TABLE Supplier(
    suppkey INT,
    name CHAR(25),
    address VARCHAR(40),
    nationkey INT,
    phone CHAR(25),
    acctbal DECIMAL(10,2),
    comment VARCHAR(101),
    CONSTRAINT PK_Supplier PRIMARY KEY(suppkey),
    CONSTRAINT FK_Supplier FOREIGN KEY(nationkey) REFERENCES Nation(nationkey)
);
-- 4. 创建 Part 表
CREATE TABLE Part(
    partkey INT,
    name VARCHAR(55),
    mfgr CHAR(55),
    brand CHAR(10),
    type VARCHAR(25),
    size INT,
    container CHAR(10),
    retailprice DECIMAL(10,2),
    comment VARCHAR(23),
    CONSTRAINT PK_Part PRIMARY KEY(partkey),
    CONSTRAINT CK_Part_Price CHECK(retailprice>0)
);
-- 5. 创建 PartSupp 表
CREATE TABLE PartSupp(
    partkey INT,
    suppkey INT,
    availqty INT,
    supplycost DECIMAL(10,2),
    comment VARCHAR(199),
    CONSTRAINT PK_PartSupp PRIMARY KEY(partkey,suppkey),
    CONSTRAINT FK_PartSupp1 FOREIGN KEY(partkey) REFERENCES Part(partkey),
    CONSTRAINT FK_PartSupp2 FOREIGN KEY(suppkey) REFERENCES Supplier(suppkey),
    CONSTRAINT CK_PartSupp_AvailQty CHECK(availqty>=0)
);
-- 6. 创建 Customer 表 (修正了原图中的 Mmktsegment 拼写)
CREATE TABLE Customer(
    custkey INT,
    name VARCHAR(25),
    address VARCHAR(40),
    nationkey INT,
    phone CHAR(15),
    acctbal DECIMAL(10,2),
    mktsegment CHAR(10),
    comment VARCHAR(117),
    CONSTRAINT PK_Customer PRIMARY KEY(custkey),
    CONSTRAINT FK_Customer FOREIGN KEY(nationkey) REFERENCES nation(nationkey)
);
-- 7. 创建 Orders 表
CREATE TABLE Orders(
    orderkey INT,
    custkey INT,
    orderstatus CHAR(1),
    totalprice DECIMAL(10,2),
    orderdate DATE,
    orderpriority CHAR(15),
    clerk CHAR(15),
    shippriority INT,
    comment VARCHAR(79),
    CONSTRAINT PK_Orders PRIMARY KEY(orderkey),
    CONSTRAINT FK_Orders FOREIGN KEY(custkey) REFERENCES customer(custkey)
);
-- 8. 创建 Lineitem 表
CREATE TABLE Lineitem(
    orderkey INT,
    partkey INT,
    suppkey INT,
    linenumber INT,
    quantity DECIMAL(10,2),
    extendedprice DECIMAL(10,2),
    discount DECIMAL(10,2),
    tax DECIMAL(10,2),
    returnflag CHAR(1),
    linestatus CHAR(1),
    shipdate DATE,
    commitdate DATE,
    receiptdate DATE,
    shipinstruct CHAR(25),
    shipmode CHAR(10),
    comment VARCHAR(44),
    CONSTRAINT PK_Lineitem PRIMARY KEY(orderkey,linenumber),
    CONSTRAINT FK_Lineitem1 FOREIGN KEY(orderkey) REFERENCES orders(orderkey),
    CONSTRAINT FK_Lineitem2 FOREIGN KEY(partkey,suppkey) REFERENCES partsupp(partkey,suppkey)
);
-- 9. 创建 StockAlert_Log 表 
CREATE TABLE StockAlert_Log(
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    partkey INT NOT NULL,
    suppkey INT NOT NULL,
    alert_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 插入测试数据（注意：此语句如果运行在已有主键0的库中会报错）
INSERT INTO Region (regionkey, name, comment) VALUES (0, 'ANTARTICA', 'Antartica region');

-- 修改 Nation 表的外键约束，增加级联删除 (ON DELETE CASCADE)
ALTER TABLE nation DROP FOREIGN KEY FK_Nation;
ALTER TABLE Nation ADD CONSTRAINT FK_Nation FOREIGN KEY(regionkey) REFERENCES region(regionkey) ON DELETE CASCADE;




DELIMITER $$
CREATE TRIGGER trg_partsupp_lowstock
AFTER UPDATE ON partsupp
FOR EACH ROW
BEGIN
    IF NEW.availqty<10 AND OLD.availqty>=10 THEN
        INSERT INTO stockalert_log(partkey,suppkey) VALUES 
        (NEW.partkey,NEW.suppkey);
    END IF;
END$$
DELIMITER ;





SELECT * FROM customer;
SELECT * FROM lineitem;
SELECT * FROM nation;
SELECT * FROM orders;
SELECT * FROM part;
SELECT * FROM partsupp;
SELECT * FROM region;
SELECT * FROM supplier;

-- 复杂查询 1：多表连接、分组、聚合与过滤
SELECT N.name, COUNT(DISTINCT S.suppkey) AS countsuppkey, COUNT(DISTINCT PS.partkey) AS countpartkey, SUM(PS.availqty) AS sumavailqty, AVG(PS.supplycost) AS avgsupplycost
FROM nation N, supplier S, partsupp PS
WHERE N.nationkey=S.nationkey AND S.suppkey=PS.suppkey
GROUP BY N.name
HAVING SUM(PS.availqty)>500;

-- 复杂查询 2：相关子查询（查询余额大于所在国家平均余额的客户）
SELECT C.name, N.name, C.acctbal
FROM nation N, customer C
WHERE C.nationkey=N.nationkey AND C.acctbal > 
(
    SELECT AVG(Cu.acctbal)
    FROM customer Cu, nation Na
    WHERE C.nationkey=Cu.nationkey
);

-- 复杂查询 3：使用 NOT EXISTS（查询没有下过订单的客户）
SELECT C.name
FROM customer C
WHERE NOT EXISTS(
    SELECT *
    FROM orders O
    WHERE C.custkey=O.custkey
);

-- 触发触发器测试：更新数据，观察库存告警日志表的变化 
UPDATE partsupp
SET availqty=5
WHERE availqty=5000;

UPDATE partsupp
SET availqty=12
WHERE availqty=2000;

-- 查看触发器执行结果
SELECT *
FROM stockalert_log;