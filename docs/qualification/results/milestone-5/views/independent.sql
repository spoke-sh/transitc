CREATE TABLE view_items (id BIGINT PRIMARY KEY, note TEXT);
INSERT INTO view_items VALUES (1, NULL);
INSERT INTO view_items VALUES (2, 'visible');
CREATE VIEW selected_items AS SELECT id AS item, note FROM view_items WHERE id = 2;

CREATE TABLE other_items (id BIGINT PRIMARY KEY, note TEXT);
INSERT INTO other_items VALUES (3, NULL);
INSERT INTO other_items VALUES (4, 'visible');
CREATE VIEW other_selected AS SELECT id AS item, note FROM other_items WHERE id = 4;
