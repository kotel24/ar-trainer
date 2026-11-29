SELECT s.scenario_id, s.title, s.time_norm_sec, s.pass_score,
       st.step_no, st.action,
       EXISTS (
           SELECT 1
           FROM trainer.dependencies AS d
           WHERE d.required_step_id = st.step_id AND d.dangerous
       ) AS critical
FROM trainer.scenarios AS s
JOIN trainer.steps AS st USING (scenario_id)
ORDER BY s.scenario_id, st.step_no;

SELECT a.attempt_id, i.order_no, w.full_name AS trainee,
       a.duration_sec, a.score, a.result, count(e.step_id) AS error_count
FROM trainer.attempts AS a
JOIN trainer.internships AS i USING (order_no)
JOIN trainer.workers AS w ON w.worker_id = i.trainee_id
LEFT JOIN trainer.errors AS e USING (attempt_id)
GROUP BY a.attempt_id, i.order_no, w.full_name
ORDER BY a.attempt_id;

SELECT a.attempt_id, a.seq_no, s.step_no, s.action, a.time_sec
FROM trainer.actions AS a
JOIN trainer.steps AS s USING (step_id)
ORDER BY a.attempt_id, a.seq_no;

SELECT e.attempt_id, s.step_no, s.action, e.kind_code,
       k.title AS error_title, k.penalty, k.stops_attempt
FROM trainer.errors AS e
JOIN trainer.steps AS s USING (step_id)
JOIN trainer.error_kinds AS k USING (kind_code)
ORDER BY e.attempt_id, s.step_no;

SELECT 'dependencies' AS source_table, d.step_id AS record_id, d.required_step_id AS step_id
FROM trainer.dependencies AS d
JOIN trainer.steps AS step ON step.step_id = d.step_id
JOIN trainer.steps AS required ON required.step_id = d.required_step_id
WHERE step.scenario_id <> required.scenario_id
UNION ALL
SELECT 'actions', a.attempt_id, a.step_id
FROM trainer.actions AS a
JOIN trainer.attempts USING (attempt_id)
JOIN trainer.internships AS i USING (order_no)
JOIN trainer.steps AS s USING (step_id)
WHERE i.scenario_id <> s.scenario_id
UNION ALL
SELECT 'errors', e.attempt_id, e.step_id
FROM trainer.errors AS e
JOIN trainer.attempts USING (attempt_id)
JOIN trainer.internships AS i USING (order_no)
JOIN trainer.steps AS s USING (step_id)
WHERE i.scenario_id <> s.scenario_id
ORDER BY source_table, record_id, step_id;
