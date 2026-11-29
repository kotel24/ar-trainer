BEGIN;

INSERT INTO trainer.workers (worker_id, full_name, profession) VALUES
    (1001, 'Сидоров Артём Игоревич', 'сверловщик'),
    (1002, 'Белов Николай Петрович', 'сверловщик'),
    (1003, 'Громова Ольга Сергеевна', 'мастер участка');

INSERT INTO trainer.scenarios (scenario_id, title, machine_model, time_norm_sec, pass_score) VALUES
    (1, 'Подготовка станка 2Н135 и сверление отверстия', '2Н135', 600, 80);

INSERT INTO trainer.steps (step_id, scenario_id, step_no, action) VALUES
    (101, 1, 1, 'Надеть защитные очки'),
    (102, 1, 2, 'Застегнуть спецодежду'),
    (103, 1, 3, 'Снять перчатки'),
    (104, 1, 4, 'Осмотреть ограждения и органы управления'),
    (105, 1, 5, 'Закрепить заготовку в тисках'),
    (106, 1, 6, 'Установить сверло в патрон'),
    (107, 1, 7, 'Вынуть ключ из патрона'),
    (108, 1, 8, 'Выставить частоту вращения шпинделя'),
    (109, 1, 9, 'Выставить подачу'),
    (110, 1, 10, 'Выполнить пробный пуск на холостом ходу'),
    (111, 1, 11, 'Просверлить отверстие'),
    (112, 1, 12, 'Остановить шпиндель');

INSERT INTO trainer.dependencies (step_id, required_step_id, dangerous) VALUES
    (104, 101, FALSE),
    (104, 102, FALSE),
    (105, 104, FALSE),
    (106, 104, FALSE),
    (107, 106, FALSE),
    (108, 106, FALSE),
    (109, 106, FALSE),
    (110, 101, TRUE),
    (110, 102, TRUE),
    (110, 103, TRUE),
    (110, 107, TRUE),
    (110, 108, FALSE),
    (110, 109, FALSE),
    (111, 105, TRUE),
    (111, 110, TRUE),
    (112, 111, FALSE);

INSERT INTO trainer.internships (order_no, order_date, trainee_id, mentor_id, master_id, scenario_id, machine_no, shifts, conclusion, conclusion_date, completion_date, admission_order_no) VALUES
    (47, '2026-10-12', 1001, 1002, 1003, 1, 'СВ-014', 3, 'навыки достаточны', '2026-10-14', '2026-10-14', 52);

INSERT INTO trainer.attempts (attempt_id, order_no, started_at, duration_sec, score, result) VALUES
    (1, 47, '2026-10-12 10:20', 420, 0, 'остановлена'),
    (2, 47, '2026-10-13 10:05', 560, 75, 'не сдано'),
    (3, 47, '2026-10-14 09:50', 470, 100, 'сдано');

INSERT INTO trainer.actions (attempt_id, seq_no, step_id, time_sec) VALUES
    (1, 1, 101, 60),
    (1, 2, 102, 120),
    (1, 3, 104, 180),
    (1, 4, 106, 240),
    (1, 5, 108, 300),
    (1, 6, 109, 360),
    (1, 7, 110, 420),
    (2, 1, 101, 45),
    (2, 2, 103, 90),
    (2, 3, 102, 135),
    (2, 4, 106, 180),
    (2, 5, 104, 225),
    (2, 6, 106, 270),
    (2, 7, 107, 315),
    (2, 8, 105, 360),
    (2, 9, 109, 405),
    (2, 10, 108, 450),
    (2, 11, 110, 495),
    (2, 12, 111, 540),
    (3, 1, 102, 39),
    (3, 2, 101, 78),
    (3, 3, 104, 117),
    (3, 4, 106, 156),
    (3, 5, 107, 195),
    (3, 6, 103, 234),
    (3, 7, 105, 273),
    (3, 8, 109, 312),
    (3, 9, 108, 351),
    (3, 10, 110, 390),
    (3, 11, 111, 429),
    (3, 12, 112, 468);

INSERT INTO trainer.error_kinds (kind_code, title, penalty, stops_attempt) VALUES
    ('ORDER', 'Нарушен порядок шагов', 10, FALSE),
    ('SKIP', 'Шаг пропущен', 15, FALSE),
    ('DANGER', 'Опасное действие', 100, TRUE);

INSERT INTO trainer.errors (attempt_id, step_id, kind_code) VALUES
    (1, 110, 'DANGER'),
    (2, 106, 'ORDER'),
    (2, 112, 'SKIP');

COMMIT;
