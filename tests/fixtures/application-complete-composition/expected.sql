CREATE TABLE oracle_machines (id BIGINT PRIMARY KEY);
CREATE TABLE oracle_sites (id BIGINT PRIMARY KEY);
CREATE TABLE oracle_notes (id BIGINT PRIMARY KEY, note TEXT);
CREATE TABLE oracle_audit (id BIGINT PRIMARY KEY, tag TEXT NOT NULL);
CREATE STREAM oracle_events (request_id BIGINT NOT NULL, id BIGINT NOT NULL, state TEXT NOT NULL, day DATE NOT NULL, amount NUMERIC(23,2) NOT NULL, data JSON NOT NULL, span INTERVAL NOT NULL);
CREATE QUEUE oracle_jobs (id BIGINT NOT NULL, target STRUCT(tag TEXT NOT NULL, machine STRUCT(id BIGINT NOT NULL), site STRUCT(id BIGINT NOT NULL)) NOT NULL, reject BOOLEAN NOT NULL) WITH (lease_duration = '120s', max_lease_duration = '120s');
INSERT INTO oracle_machines VALUES (7);
INSERT INTO oracle_sites VALUES (9);
INSERT INTO oracle_notes VALUES (1, 'present'), (2, NULL);
CREATE VIEW oracle_visible AS SELECT id, tag FROM oracle_audit WHERE id > 0;
CREATE DATAFLOW oracle_route FROM QUEUE oracle_jobs AS command AS BEGIN
  BEGIN ATOMIC
    LET target = command.target;
    REQUIRE target IS NOT NULL AND
      ((target.tag = 'machine' AND target.machine IS NOT NULL AND target.site IS NULL) OR
       (target.tag = 'site' AND target.machine IS NULL AND target.site IS NOT NULL)) ELSE 'InvalidVariant';
    IF target.tag = 'machine' THEN
      LET machine = SELECT id FROM oracle_machines WHERE id = target.machine.id;
      REQUIRE machine IS NOT NULL ELSE 'MissingMachine';
      INSERT INTO oracle_audit VALUES (command.id, 'machine') ON CONFLICT (id) DO ASSERT SAME ROW;
    ELSE
      LET site = SELECT id FROM oracle_sites WHERE id = target.site.id;
      REQUIRE site IS NOT NULL ELSE 'MissingSite';
      INSERT INTO oracle_audit VALUES (command.id, 'site') ON CONFLICT (id) DO ASSERT SAME ROW;
    END IF;
    LET optional_note = SELECT id, note FROM oracle_notes WHERE id = command.id;
    REQUIRE optional_note IS NOT NULL ELSE 'MissingNote';
    LET required_note = SELECT id, note FROM oracle_notes WHERE id = command.id;
    REQUIRE required_note IS NOT NULL ELSE 'ExpectedOneRow';
    REQUIRE required_note.id = optional_note.id ELSE 'DifferentRow';
    LET batch MANY(2) = SELECT CELLS (id, note) FROM oracle_notes ORDER BY id;
    FOR item IN batch DO
      PRODUCE INTO oracle_events VALUES (command.id, CELL_VALUE(item.id), CELL_STATE(item.note),
        DATE '2024-02-29', DECIMAL_RESCALE(NUMERIC(23,3) '9007199254740993.125', 23, 2, HALF_EVEN),
        JSON '{"wide":9007199254740993}', INTERVAL(1,-2,3));
    END FOR;
    REQUIRE NOT command.reject ELSE 'RejectedAfterWrite';
  END;
END;
AUTHORIZE DATAFLOW oracle_route AS ROLE CURRENT_ROLE;
ACTIVATE DATAFLOW oracle_route;
