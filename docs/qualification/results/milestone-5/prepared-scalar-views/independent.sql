CREATE TABLE view_items (id BIGINT PRIMARY KEY, note TEXT);
INSERT INTO view_items VALUES (1, NULL);
INSERT INTO view_items VALUES (2, 'visible');
CREATE VIEW selected_items AS SELECT id AS item, note FROM view_items WHERE id = 2;

CREATE TABLE other_items (id BIGINT PRIMARY KEY, note TEXT);
INSERT INTO other_items VALUES (3, NULL);
INSERT INTO other_items VALUES (4, 'visible');
CREATE VIEW other_selected AS SELECT id AS item, note FROM other_items WHERE id = 4;

CREATE TABLE reading_source (id BIGINT PRIMARY KEY, day DATE, amount NUMERIC(23,3), doc JSON, span INTERVAL);
INSERT INTO reading_source VALUES (7, DATE '2000-02-29', 9007199254740993.125, JSON '{"n":9007199254740993}', INTERVAL(-2,3,-4));
INSERT INTO reading_source VALUES (1, NULL, NULL, NULL, NULL);
CREATE VIEW reading_view AS SELECT id AS reading_id, day, amount, doc, span FROM reading_source WHERE id > 1;
