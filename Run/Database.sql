IF DB_ID('ObuvStoreDB') IS NULL EXEC('CREATE DATABASE ObuvStoreDB');
GO
USE ObuvStoreDB;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF OBJECT_ID('dbo.Products','U') IS NOT NULL
BEGIN
 ROLLBACK;
 RETURN;
END;

CREATE TABLE dbo.Roles (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Roles VALUES (N'Авторизированный клиент');
INSERT dbo.Roles VALUES (N'Администратор');
INSERT dbo.Roles VALUES (N'Менеджер');
CREATE TABLE dbo.Statuses (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Statuses VALUES (N'Завершен');
INSERT dbo.Statuses VALUES (N'Новый');
CREATE TABLE dbo.Suppliers (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Suppliers VALUES (N'Kari');
INSERT dbo.Suppliers VALUES (N'Обувь для вас');
CREATE TABLE dbo.Brands (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Brands VALUES (N'Alessio Nesca');
INSERT dbo.Brands VALUES (N'CROSBY');
INSERT dbo.Brands VALUES (N'Kari');
INSERT dbo.Brands VALUES (N'Marco Tozzi');
INSERT dbo.Brands VALUES (N'Rieker');
INSERT dbo.Brands VALUES (N'Рос');
CREATE TABLE dbo.Categories (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Categories VALUES (N'Женская обувь');
INSERT dbo.Categories VALUES (N'Мужская обувь');
CREATE TABLE dbo.Units (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Units VALUES (N'шт.');
CREATE TABLE dbo.Kinds (Title nvarchar(100) PRIMARY KEY);
INSERT dbo.Kinds VALUES (N'Ботинки');
INSERT dbo.Kinds VALUES (N'Кеды');
INSERT dbo.Kinds VALUES (N'Кроссовки');
INSERT dbo.Kinds VALUES (N'Полуботинки');
INSERT dbo.Kinds VALUES (N'Сапоги');
INSERT dbo.Kinds VALUES (N'Тапочки');
INSERT dbo.Kinds VALUES (N'Туфли');
CREATE TABLE dbo.Accounts(
 Id int PRIMARY KEY, FullName nvarchar(200) NOT NULL,
 RoleName nvarchar(100) NOT NULL REFERENCES dbo.Roles,
 Email nvarchar(200) NOT NULL UNIQUE, Salt binary(16) NOT NULL, Digest binary(32) NOT NULL);
CREATE TABLE dbo.Points(Id int PRIMARY KEY, AddressText nvarchar(300) NOT NULL);
CREATE TABLE dbo.Products(
 Article nvarchar(32) PRIMARY KEY, Kind nvarchar(100) NOT NULL REFERENCES dbo.Kinds,
 Unit nvarchar(100) NOT NULL REFERENCES dbo.Units, Price decimal(12,2) NOT NULL CHECK(Price>=0),
 Supplier nvarchar(100) NOT NULL REFERENCES dbo.Suppliers,
 Brand nvarchar(100) NOT NULL REFERENCES dbo.Brands,
 Category nvarchar(100) NOT NULL REFERENCES dbo.Categories,
 Discount int NOT NULL CHECK(Discount BETWEEN 0 AND 100),
 MinSize int NOT NULL CHECK(MinSize>0), MaxSize int NOT NULL CHECK(MaxSize<=100),
 Details nvarchar(max) NOT NULL, Photo nvarchar(255), CHECK(MaxSize>=MinSize));
CREATE TABLE dbo.Stock(
 Article nvarchar(32) REFERENCES dbo.Products ON DELETE CASCADE,
 ShoeSize int CHECK(ShoeSize BETWEEN 1 AND 100), Qty int NOT NULL CHECK(Qty>=0),
 PRIMARY KEY(Article,ShoeSize));
CREATE TABLE dbo.Orders(
 Id int IDENTITY PRIMARY KEY, Ordered date, Delivery date NOT NULL,
 PointId int NOT NULL REFERENCES dbo.Points, CustomerId int NOT NULL REFERENCES dbo.Accounts,
 PickupCode int NOT NULL CHECK(PickupCode BETWEEN 100 AND 999),
 StateName nvarchar(100) NOT NULL REFERENCES dbo.Statuses, CHECK(Delivery>=Ordered));
CREATE TABLE dbo.OrderItems(
 OrderId int REFERENCES dbo.Orders ON DELETE CASCADE,
 Article nvarchar(32) REFERENCES dbo.Products, Qty int NOT NULL CHECK(Qty>0),
 PRIMARY KEY(OrderId,Article));
INSERT dbo.Accounts VALUES (1, N'Никифорова Весения Николаевна', N'Администратор', N'94d5ous@gmail.com', 0x539d97b26f9cd4eb3340f117a384abf6, 0xedd8bdd9cb8f512ebcc14a530733b9d05c7b11c68df1efc2569deb3d6618ed53);
INSERT dbo.Accounts VALUES (2, N'Сазонов Руслан Германович', N'Администратор', N'uth4iz@mail.com', 0x9b231b7602f16e5cdf8e267023f9c4b2, 0x32b87f964d68d0cd3ecda33ba6e5cc7b4b74564eec588008dc979617c1c7cdfa);
INSERT dbo.Accounts VALUES (3, N'Одинцов Серафим Артёмович', N'Администратор', N'yzls62@outlook.com', 0xdcb5a38679c914623a0bdb70d62bd229, 0x13b324e1800d94f8399b55f26dfc23d5dda9bbf2d51d2ba5abc4b1260902e51b);
INSERT dbo.Accounts VALUES (4, N'Степанов Михаил Артёмович', N'Менеджер', N'1diph5e@tutanota.com', 0xeacd81f7dff7462a6cec41c234781680, 0xf9e17777b86da3209acc78bfca3c9d98a82bb70b30cf772c719e484a17ad395e);
INSERT dbo.Accounts VALUES (5, N'Ворсин Петр Евгеньевич', N'Менеджер', N'tjde7c@yahoo.com', 0x03940be515e146ef3730ede62d6feae1, 0xec039d976b7607d055b7bfa4cc28e11da89bd1c985535c3ac4b2b4b16db7ec34);
INSERT dbo.Accounts VALUES (6, N'Старикова Елена Павловна', N'Менеджер', N'wpmrc3do@tutanota.com', 0x249056ddf9623d2741bcfa5c1443e71b, 0x81dcdd40a8f18f863bfe5414d44834dd06fd567b9965e11e48170c3ee902b631);
INSERT dbo.Accounts VALUES (7, N'Михайлюк Анна Вячеславовна', N'Авторизированный клиент', N'5d4zbu@tutanota.com', 0x8039387e0eeb93b9384c44759f2725bb, 0xf5ecba7abfb3d00b21d6aa8c88a28c1db11e83604810b820ecd6f15fe2c03528);
INSERT dbo.Accounts VALUES (8, N'Ситдикова Елена Анатольевна', N'Авторизированный клиент', N'ptec8ym@yahoo.com', 0x3d559b51d3774bcd01d44fc6167d349c, 0x5f6e00a111b4c0f0f67933e5cc37e9da1c66b81d4a6e51e84c0a18b8bb1bf66f);
INSERT dbo.Accounts VALUES (9, N'Ворсин Петр Евгеньевич', N'Авторизированный клиент', N'1qz4kw@mail.com', 0x40687fe5cafbafadfef7af31fd3d7c57, 0xa3ea0cecc891754760ff8558092f628a92060d64cdb6b20273b0961c065afa4c);
INSERT dbo.Accounts VALUES (10, N'Старикова Елена Павловна', N'Авторизированный клиент', N'4np6se@mail.com', 0xdbc2fb38159ca61a0844c98734af86f2, 0x4643f4ef30c987311cba5873ad4068cbd401fac13609649e7d2fddcbf5085a22);
INSERT dbo.Points VALUES (1, N'420151, г. Лесной, ул. Вишневая, 32');
INSERT dbo.Points VALUES (2, N'125061, г. Лесной, ул. Подгорная, 8');
INSERT dbo.Points VALUES (3, N'630370, г. Лесной, ул. Шоссейная, 24');
INSERT dbo.Points VALUES (4, N'400562, г. Лесной, ул. Зеленая, 32');
INSERT dbo.Points VALUES (5, N'614510, г. Лесной, ул. Маяковского, 47');
INSERT dbo.Points VALUES (6, N'410542, г. Лесной, ул. Светлая, 46');
INSERT dbo.Points VALUES (7, N'620839, г. Лесной, ул. Цветочная, 8');
INSERT dbo.Points VALUES (8, N'443890, г. Лесной, ул. Коммунистическая, 1');
INSERT dbo.Points VALUES (9, N'603379, г. Лесной, ул. Спортивная, 46');
INSERT dbo.Points VALUES (10, N'603721, г. Лесной, ул. Гоголя, 41');
INSERT dbo.Points VALUES (11, N'410172, г. Лесной, ул. Северная, 13');
INSERT dbo.Points VALUES (12, N'614611, г. Лесной, ул. Молодежная, 50');
INSERT dbo.Points VALUES (13, N'454311, г.Лесной, ул. Новая, 19');
INSERT dbo.Points VALUES (14, N'660007, г.Лесной, ул. Октябрьская, 19');
INSERT dbo.Points VALUES (15, N'603036, г. Лесной, ул. Садовая, 4');
INSERT dbo.Points VALUES (16, N'394060, г.Лесной, ул. Фрунзе, 43');
INSERT dbo.Points VALUES (17, N'410661, г. Лесной, ул. Школьная, 50');
INSERT dbo.Points VALUES (18, N'625590, г. Лесной, ул. Коммунистическая, 20');
INSERT dbo.Points VALUES (19, N'625683, г. Лесной, ул. 8 Марта');
INSERT dbo.Points VALUES (20, N'450983, г.Лесной, ул. Комсомольская, 26');
INSERT dbo.Points VALUES (21, N'394782, г. Лесной, ул. Чехова, 3');
INSERT dbo.Points VALUES (22, N'603002, г. Лесной, ул. Дзержинского, 28');
INSERT dbo.Points VALUES (23, N'450558, г. Лесной, ул. Набережная, 30');
INSERT dbo.Points VALUES (24, N'344288, г. Лесной, ул. Чехова, 1');
INSERT dbo.Points VALUES (25, N'614164, г.Лесной,  ул. Степная, 30');
INSERT dbo.Points VALUES (26, N'394242, г. Лесной, ул. Коммунистическая, 43');
INSERT dbo.Points VALUES (27, N'660540, г. Лесной, ул. Солнечная, 25');
INSERT dbo.Points VALUES (28, N'125837, г. Лесной, ул. Шоссейная, 40');
INSERT dbo.Points VALUES (29, N'125703, г. Лесной, ул. Партизанская, 49');
INSERT dbo.Points VALUES (30, N'625283, г. Лесной, ул. Победы, 46');
INSERT dbo.Points VALUES (31, N'614753, г. Лесной, ул. Полевая, 35');
INSERT dbo.Points VALUES (32, N'426030, г. Лесной, ул. Маяковского, 44');
INSERT dbo.Points VALUES (33, N'450375, г. Лесной ул. Клубная, 44');
INSERT dbo.Points VALUES (34, N'625560, г. Лесной, ул. Некрасова, 12');
INSERT dbo.Points VALUES (35, N'630201, г. Лесной, ул. Комсомольская, 17');
INSERT dbo.Points VALUES (36, N'190949, г. Лесной, ул. Мичурина, 26');
INSERT dbo.Products VALUES (N'А112Т4', N'Ботинки', N'шт.', 4990, N'Kari', N'Kari', N'Женская обувь', 3, 36, 41, N'Женские Ботинки демисезонные kari', N'1.png');
INSERT dbo.Stock VALUES (N'А112Т4', 37, 2);
INSERT dbo.Stock VALUES (N'А112Т4', 38, 4);
INSERT dbo.Products VALUES (N'F635R4', N'Ботинки', N'шт.', 3244, N'Обувь для вас', N'Marco Tozzi', N'Женская обувь', 2, 36, 41, N'Ботинки Marco Tozzi женские демисезонные, размер 39, цвет бежевый', N'2.png');
INSERT dbo.Stock VALUES (N'F635R4', 38, 5);
INSERT dbo.Stock VALUES (N'F635R4', 39, 8);
INSERT dbo.Products VALUES (N'H782T5', N'Туфли', N'шт.', 4499, N'Kari', N'Kari', N'Мужская обувь', 4, 40, 45, N'Туфли kari мужские классика MYZ21AW-450A, размер 43, цвет: черный', N'3.png');
INSERT dbo.Stock VALUES (N'H782T5', 42, 2);
INSERT dbo.Stock VALUES (N'H782T5', 43, 3);
INSERT dbo.Products VALUES (N'G783F5', N'Ботинки', N'шт.', 5900, N'Kari', N'Рос', N'Мужская обувь', 2, 40, 45, N'Мужские ботинки Рос-Обувь кожаные с натуральным мехом', N'4.png');
INSERT dbo.Stock VALUES (N'G783F5', 41, 3);
INSERT dbo.Stock VALUES (N'G783F5', 42, 5);
INSERT dbo.Products VALUES (N'J384T6', N'Ботинки', N'шт.', 3800, N'Обувь для вас', N'Rieker', N'Мужская обувь', 2, 40, 45, N'B3430/14 Полуботинки мужские Rieker', N'5.png');
INSERT dbo.Stock VALUES (N'J384T6', 42, 6);
INSERT dbo.Stock VALUES (N'J384T6', 43, 10);
INSERT dbo.Products VALUES (N'D572U8', N'Кроссовки', N'шт.', 4100, N'Обувь для вас', N'Рос', N'Мужская обувь', 3, 40, 45, N'129615-4 Кроссовки мужские', N'6.png');
INSERT dbo.Stock VALUES (N'D572U8', 41, 2);
INSERT dbo.Stock VALUES (N'D572U8', 44, 4);
INSERT dbo.Products VALUES (N'F572H7', N'Туфли', N'шт.', 2700, N'Kari', N'Marco Tozzi', N'Женская обувь', 2, 36, 41, N'Туфли Marco Tozzi женские летние, размер 39, цвет черный', N'7.png');
INSERT dbo.Stock VALUES (N'F572H7', 38, 6);
INSERT dbo.Stock VALUES (N'F572H7', 39, 8);
INSERT dbo.Products VALUES (N'D329H3', N'Полуботинки', N'шт.', 1890, N'Обувь для вас', N'Alessio Nesca', N'Женская обувь', 4, 36, 41, N'Полуботинки Alessio Nesca женские 3-30797-47, размер 37, цвет: бордовый', N'8.png');
INSERT dbo.Stock VALUES (N'D329H3', 37, 4);
INSERT dbo.Products VALUES (N'B320R5', N'Туфли', N'шт.', 4300, N'Kari', N'Rieker', N'Женская обувь', 2, 36, 41, N'Туфли Rieker женские демисезонные, размер 41, цвет коричневый', N'9.jpg');
INSERT dbo.Stock VALUES (N'B320R5', 40, 2);
INSERT dbo.Stock VALUES (N'B320R5', 41, 4);
INSERT dbo.Products VALUES (N'G432E4', N'Туфли', N'шт.', 2800, N'Kari', N'Kari', N'Женская обувь', 3, 36, 41, N'Туфли kari женские TR-YR-413017, размер 37, цвет: черный', N'10.jpg');
INSERT dbo.Stock VALUES (N'G432E4', 37, 10);
INSERT dbo.Stock VALUES (N'G432E4', 38, 5);
INSERT dbo.Products VALUES (N'S213E3', N'Полуботинки', N'шт.', 2156, N'Обувь для вас', N'CROSBY', N'Мужская обувь', 3, 40, 45, N'407700/01-01 Полуботинки мужские CROSBY', NULL);
INSERT dbo.Stock VALUES (N'S213E3', 41, 3);
INSERT dbo.Stock VALUES (N'S213E3', 42, 3);
INSERT dbo.Products VALUES (N'E482R4', N'Полуботинки', N'шт.', 1800, N'Kari', N'Kari', N'Женская обувь', 2, 36, 41, N'Полуботинки kari женские MYZ20S-149, размер 41, цвет: черный', NULL);
INSERT dbo.Stock VALUES (N'E482R4', 40, 6);
INSERT dbo.Stock VALUES (N'E482R4', 41, 8);
INSERT dbo.Products VALUES (N'S634B5', N'Кеды', N'шт.', 5500, N'Обувь для вас', N'CROSBY', N'Мужская обувь', 3, 40, 45, N'Кеды Caprice мужские демисезонные, размер 42, цвет черный', NULL);
INSERT dbo.Stock VALUES (N'S634B5', 42, 0);
INSERT dbo.Products VALUES (N'K345R4', N'Полуботинки', N'шт.', 2100, N'Обувь для вас', N'CROSBY', N'Мужская обувь', 2, 40, 45, N'407700/01-02 Полуботинки мужские CROSBY', NULL);
INSERT dbo.Stock VALUES (N'K345R4', 43, 3);
INSERT dbo.Products VALUES (N'O754F4', N'Туфли', N'шт.', 5400, N'Обувь для вас', N'Rieker', N'Женская обувь', 4, 36, 41, N'Туфли женские демисезонные Rieker артикул 55073-68/37', NULL);
INSERT dbo.Stock VALUES (N'O754F4', 37, 9);
INSERT dbo.Stock VALUES (N'O754F4', 38, 9);
INSERT dbo.Products VALUES (N'G531F4', N'Ботинки', N'шт.', 6600, N'Kari', N'Kari', N'Женская обувь', 12, 36, 41, N'Ботинки женские зимние ROMER арт. 893167-01 Черный', NULL);
INSERT dbo.Stock VALUES (N'G531F4', 38, 4);
INSERT dbo.Stock VALUES (N'G531F4', 39, 5);
INSERT dbo.Products VALUES (N'J542F5', N'Тапочки', N'шт.', 500, N'Kari', N'Kari', N'Мужская обувь', 13, 40, 45, N'Тапочки мужские Арт.70701-55-67син р.41', NULL);
INSERT dbo.Stock VALUES (N'J542F5', 41, 0);
INSERT dbo.Products VALUES (N'B431R5', N'Ботинки', N'шт.', 2700, N'Обувь для вас', N'Rieker', N'Мужская обувь', 2, 40, 45, N'Мужские кожаные ботинки/мужские ботинки', NULL);
INSERT dbo.Stock VALUES (N'B431R5', 42, 5);
INSERT dbo.Products VALUES (N'P764G4', N'Туфли', N'шт.', 6800, N'Kari', N'CROSBY', N'Женская обувь', 15, 36, 41, N'Туфли женские, ARGO, размер 38', N'11.png');
INSERT dbo.Stock VALUES (N'P764G4', 38, 10);
INSERT dbo.Stock VALUES (N'P764G4', 39, 5);
INSERT dbo.Products VALUES (N'C436G5', N'Ботинки', N'шт.', 10200, N'Kari', N'Alessio Nesca', N'Женская обувь', 15, 36, 41, N'Ботинки женские, ARGO, размер 40', NULL);
INSERT dbo.Stock VALUES (N'C436G5', 39, 4);
INSERT dbo.Stock VALUES (N'C436G5', 40, 5);
INSERT dbo.Products VALUES (N'F427R5', N'Ботинки', N'шт.', 11800, N'Обувь для вас', N'Rieker', N'Женская обувь', 15, 36, 41, N'Ботинки на молнии с декоративной пряжкой FRAU', NULL);
INSERT dbo.Stock VALUES (N'F427R5', 37, 5);
INSERT dbo.Stock VALUES (N'F427R5', 38, 6);
INSERT dbo.Products VALUES (N'N457T5', N'Полуботинки', N'шт.', 4600, N'Kari', N'CROSBY', N'Женская обувь', 3, 36, 41, N'Полуботинки Ботинки черные зимние, мех', NULL);
INSERT dbo.Stock VALUES (N'N457T5', 38, 6);
INSERT dbo.Stock VALUES (N'N457T5', 39, 7);
INSERT dbo.Products VALUES (N'D364R4', N'Туфли', N'шт.', 12400, N'Kari', N'Kari', N'Женская обувь', 16, 36, 41, N'Туфли Luiza Belly женские Kate-lazo черные из натуральной замши', NULL);
INSERT dbo.Stock VALUES (N'D364R4', 37, 5);
INSERT dbo.Products VALUES (N'S326R5', N'Тапочки', N'шт.', 9900, N'Обувь для вас', N'CROSBY', N'Мужская обувь', 17, 40, 45, N'Мужские кожаные тапочки "Профиль С.Дали"', NULL);
INSERT dbo.Stock VALUES (N'S326R5', 42, 7);
INSERT dbo.Stock VALUES (N'S326R5', 43, 8);
INSERT dbo.Products VALUES (N'L754R4', N'Полуботинки', N'шт.', 1700, N'Kari', N'Kari', N'Женская обувь', 2, 36, 41, N'Полуботинки kari женские WB2020SS-26, размер 38, цвет: черный', NULL);
INSERT dbo.Stock VALUES (N'L754R4', 38, 7);
INSERT dbo.Products VALUES (N'M542T5', N'Кроссовки', N'шт.', 2800, N'Обувь для вас', N'Rieker', N'Мужская обувь', 18, 40, 45, N'Кроссовки мужские TOFA', NULL);
INSERT dbo.Stock VALUES (N'M542T5', 42, 3);
INSERT dbo.Products VALUES (N'D268G5', N'Туфли', N'шт.', 4399, N'Обувь для вас', N'Rieker', N'Женская обувь', 3, 36, 41, N'Туфли Rieker женские демисезонные, размер 36, цвет коричневый', NULL);
INSERT dbo.Stock VALUES (N'D268G5', 36, 6);
INSERT dbo.Stock VALUES (N'D268G5', 37, 6);
INSERT dbo.Products VALUES (N'T324F5', N'Сапоги', N'шт.', 4699, N'Kari', N'CROSBY', N'Женская обувь', 2, 36, 41, N'Сапоги замша Цвет: синий', N'12.png');
INSERT dbo.Stock VALUES (N'T324F5', 38, 5);
INSERT dbo.Products VALUES (N'K358H6', N'Тапочки', N'шт.', 599, N'Kari', N'Rieker', N'Мужская обувь', 20, 40, 45, N'Тапочки мужские син р.41', NULL);
INSERT dbo.Stock VALUES (N'K358H6', 41, 2);
INSERT dbo.Products VALUES (N'H535R5', N'Ботинки', N'шт.', 2300, N'Обувь для вас', N'Rieker', N'Женская обувь', 2, 36, 41, N'Женские Ботинки демисезонные', NULL);
INSERT dbo.Stock VALUES (N'H535R5', 37, 3);
INSERT dbo.Stock VALUES (N'H535R5', 38, 4);
INSERT dbo.Orders VALUES (N'20250227', N'20250420', 1, 4, 901, N'Завершен');
INSERT dbo.OrderItems VALUES (1, N'А112Т4', 2);
INSERT dbo.OrderItems VALUES (1, N'F635R4', 2);
INSERT dbo.Orders VALUES (N'20220928', N'20250421', 11, 1, 902, N'Завершен');
INSERT dbo.OrderItems VALUES (2, N'H782T5', 1);
INSERT dbo.OrderItems VALUES (2, N'G783F5', 1);
INSERT dbo.Orders VALUES (N'20250321', N'20250422', 2, 2, 903, N'Завершен');
INSERT dbo.OrderItems VALUES (3, N'J384T6', 10);
INSERT dbo.OrderItems VALUES (3, N'D572U8', 10);
INSERT dbo.Orders VALUES (N'20250220', N'20250423', 11, 3, 904, N'Завершен');
INSERT dbo.OrderItems VALUES (4, N'F572H7', 5);
INSERT dbo.OrderItems VALUES (4, N'D329H3', 4);
INSERT dbo.Orders VALUES (N'20250317', N'20250424', 2, 4, 905, N'Завершен');
INSERT dbo.OrderItems VALUES (5, N'А112Т4', 2);
INSERT dbo.OrderItems VALUES (5, N'F635R4', 2);
INSERT dbo.Orders VALUES (N'20250301', N'20250425', 15, 1, 906, N'Завершен');
INSERT dbo.OrderItems VALUES (6, N'H782T5', 1);
INSERT dbo.OrderItems VALUES (6, N'G783F5', 1);
INSERT dbo.Orders VALUES (NULL, N'20250426', 3, 2, 907, N'Завершен');
INSERT dbo.OrderItems VALUES (7, N'J384T6', 10);
INSERT dbo.OrderItems VALUES (7, N'D572U8', 10);
INSERT dbo.Orders VALUES (N'20250331', N'20250427', 19, 3, 908, N'Новый');
INSERT dbo.OrderItems VALUES (8, N'F572H7', 5);
INSERT dbo.OrderItems VALUES (8, N'D329H3', 4);
INSERT dbo.Orders VALUES (N'20250402', N'20250428', 5, 4, 909, N'Новый');
INSERT dbo.OrderItems VALUES (9, N'B320R5', 5);
INSERT dbo.OrderItems VALUES (9, N'G432E4', 1);
INSERT dbo.Orders VALUES (N'20250403', N'20250429', 19, 4, 910, N'Новый');
INSERT dbo.OrderItems VALUES (10, N'S213E3', 5);
INSERT dbo.OrderItems VALUES (10, N'E482R4', 5);
COMMIT;
