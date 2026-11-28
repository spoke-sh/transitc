CREATE TABLE "view_items" ( ID BIGINT PRIMARY KEY , NOTE TEXT );
INSERT INTO "view_items" VALUES ( 2 , 'visible' ) , ( 1 , NULL );
CREATE VIEW "selected_items" AS SELECT ID AS ITEM , NOTE FROM "view_items" WHERE ID = 2;
SELECT ITEM , NOTE FROM "selected_items";
CREATE TABLE "other_items" ( ID BIGINT PRIMARY KEY , NOTE TEXT );
INSERT INTO "other_items" VALUES ( 4 , 'visible' ) , ( 3 , NULL );
CREATE VIEW "other_selected" AS SELECT ID AS ITEM , NOTE FROM "other_items" WHERE ID = 4;
SELECT ITEM , NOTE FROM "other_selected";
