BEGIN;

CREATE SCHEMA trainer;

CREATE TABLE trainer.workers (
    worker_id integer PRIMARY KEY CHECK (worker_id > 0),
    full_name text NOT NULL CHECK (btrim(full_name) <> ''),
    profession text NOT NULL CHECK (btrim(profession) <> '')
);

CREATE TABLE trainer.scenarios (
    scenario_id integer PRIMARY KEY CHECK (scenario_id > 0),
    title text NOT NULL CHECK (btrim(title) <> ''),
    machine_model text NOT NULL CHECK (btrim(machine_model) <> ''),
    time_norm_sec integer NOT NULL CHECK (time_norm_sec > 0),
    pass_score integer NOT NULL CHECK (pass_score BETWEEN 0 AND 100)
);

CREATE TABLE trainer.steps (
    step_id integer PRIMARY KEY CHECK (step_id > 0),
    scenario_id integer NOT NULL REFERENCES trainer.scenarios ON DELETE RESTRICT,
    step_no integer NOT NULL CHECK (step_no > 0),
    action text NOT NULL CHECK (btrim(action) <> ''),
    UNIQUE (scenario_id, step_no)
);

CREATE TABLE trainer.dependencies (
    step_id integer REFERENCES trainer.steps ON DELETE RESTRICT,
    required_step_id integer REFERENCES trainer.steps ON DELETE RESTRICT,
    dangerous boolean NOT NULL,
    PRIMARY KEY (step_id, required_step_id),
    CHECK (step_id <> required_step_id)
);

CREATE TABLE trainer.internships (
    order_no integer PRIMARY KEY CHECK (order_no > 0),
    order_date date NOT NULL,
    trainee_id integer NOT NULL REFERENCES trainer.workers ON DELETE RESTRICT,
    mentor_id integer NOT NULL REFERENCES trainer.workers ON DELETE RESTRICT,
    master_id integer NOT NULL REFERENCES trainer.workers ON DELETE RESTRICT,
    scenario_id integer NOT NULL REFERENCES trainer.scenarios ON DELETE RESTRICT,
    machine_no text NOT NULL CHECK (btrim(machine_no) <> ''),
    shifts integer NOT NULL CHECK (shifts >= 2),
    conclusion text,
    conclusion_date date CHECK (conclusion_date >= order_date),
    completion_date date CHECK (completion_date >= order_date),
    admission_order_no integer CHECK (admission_order_no > 0)
);

CREATE TABLE trainer.attempts (
    attempt_id integer PRIMARY KEY CHECK (attempt_id > 0),
    order_no integer NOT NULL REFERENCES trainer.internships ON DELETE RESTRICT,
    started_at timestamp without time zone NOT NULL,
    duration_sec integer NOT NULL CHECK (duration_sec >= 0),
    score integer CHECK (score BETWEEN 0 AND 100),
    result text CHECK (result IN ('остановлена', 'не сдано', 'сдано')),
    CONSTRAINT attempts_score_result_pair CHECK ((score IS NULL) = (result IS NULL))
);

CREATE TABLE trainer.actions (
    attempt_id integer REFERENCES trainer.attempts ON DELETE RESTRICT,
    seq_no integer CHECK (seq_no > 0),
    step_id integer NOT NULL REFERENCES trainer.steps ON DELETE RESTRICT,
    time_sec integer NOT NULL CHECK (time_sec >= 0),
    PRIMARY KEY (attempt_id, seq_no)
);

CREATE TABLE trainer.error_kinds (
    kind_code text PRIMARY KEY CHECK (btrim(kind_code) <> ''),
    title text NOT NULL CHECK (btrim(title) <> ''),
    penalty integer NOT NULL CHECK (penalty BETWEEN 0 AND 100),
    stops_attempt boolean NOT NULL,
    CONSTRAINT error_kinds_danger_stops CHECK (kind_code <> 'DANGER' OR stops_attempt)
);

CREATE TABLE trainer.errors (
    attempt_id integer REFERENCES trainer.attempts ON DELETE RESTRICT,
    step_id integer REFERENCES trainer.steps ON DELETE RESTRICT,
    kind_code text NOT NULL REFERENCES trainer.error_kinds ON DELETE RESTRICT,
    PRIMARY KEY (attempt_id, step_id)
);

CREATE INDEX dependencies_required_step_idx ON trainer.dependencies (required_step_id);
CREATE INDEX attempts_order_idx ON trainer.attempts (order_no);

COMMIT;
