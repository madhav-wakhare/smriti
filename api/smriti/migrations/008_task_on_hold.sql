-- A fourth task status, 'hold': work that is blocked or paused on purpose, kept apart from To do and Doing.
-- SQLite cannot change a CHECK constraint in place, so the table is rebuilt (the documented 12-step way;
-- the runner turns foreign keys off around each migration). Indexes and search triggers are made again.

CREATE TABLE tasks_new (
    id            INTEGER PRIMARY KEY,
    project_id    INTEGER NOT NULL REFERENCES projects,
    number        INTEGER NOT NULL,
    parent_id     INTEGER REFERENCES tasks ON DELETE SET NULL,
    title         TEXT NOT NULL,
    body          TEXT NOT NULL DEFAULT '',
    status        TEXT NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'doing', 'hold', 'done')),
    priority      INTEGER NOT NULL DEFAULT 0 CHECK (priority BETWEEN 0 AND 4),
    planned_on    TEXT,
    due_on        TEXT,
    estimate_min  INTEGER,
    repeat        TEXT NOT NULL DEFAULT 'none' CHECK (repeat IN ('none', 'daily', 'weekdays', 'weekly', 'monthly')),
    tags          TEXT NOT NULL DEFAULT '[]',
    url           TEXT,
    position      REAL NOT NULL DEFAULT 0,
    created_at    TEXT,
    updated_at    TEXT,
    status_at     TEXT,
    done_at       TEXT,
    deleted_at    TEXT,
    obsidian_path TEXT,
    obsidian_key  TEXT,
    exported_at   TEXT,
    due_time      TEXT,
    UNIQUE (project_id, number)
);

INSERT INTO tasks_new (id, project_id, number, parent_id, title, body, status, priority, planned_on, due_on,
                       estimate_min, repeat, tags, url, position, created_at, updated_at, status_at, done_at,
                       deleted_at, obsidian_path, obsidian_key, exported_at, due_time)
SELECT id, project_id, number, parent_id, title, body, status, priority, planned_on, due_on,
       estimate_min, repeat, tags, url, position, created_at, updated_at, status_at, done_at,
       deleted_at, obsidian_path, obsidian_key, exported_at, due_time
FROM tasks;

DROP TABLE tasks;
ALTER TABLE tasks_new RENAME TO tasks;

CREATE INDEX tasks_status ON tasks (status, position);
CREATE INDEX tasks_planned ON tasks (planned_on);
CREATE INDEX tasks_parent ON tasks (parent_id);
CREATE INDEX tasks_done ON tasks (done_at);

CREATE TRIGGER tasks_search_ai AFTER INSERT ON tasks WHEN new.deleted_at IS NULL BEGIN
    INSERT INTO search (kind, ref_id, title, body) VALUES ('task', new.id, new.title, new.body);
END;
CREATE TRIGGER tasks_search_au AFTER UPDATE OF title, body, deleted_at ON tasks BEGIN
    DELETE FROM search WHERE kind = 'task' AND ref_id = old.id;
    INSERT INTO search (kind, ref_id, title, body)
        SELECT 'task', new.id, new.title, new.body WHERE new.deleted_at IS NULL;
END;
CREATE TRIGGER tasks_search_ad AFTER DELETE ON tasks BEGIN
    DELETE FROM search WHERE kind = 'task' AND ref_id = old.id;
END;
