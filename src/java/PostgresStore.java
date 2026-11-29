import java.io.IOException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

final class PostgresStore implements TrainerStore {
    private final Connection connection;

    private PostgresStore(Connection connection) {
        this.connection = connection;
    }

    static PostgresStore connect() throws IOException, SQLException {
        String url = System.getenv("TRAINER_DB_URL");
        String user = System.getenv("TRAINER_DB_USER");
        if (url == null || !url.startsWith("jdbc:postgresql:") || user == null || user.isBlank()) {
            throw new IOException("Укажите TRAINER_DB_URL (jdbc:postgresql:…) и TRAINER_DB_USER.");
        }
        Connection connection = DriverManager.getConnection(url, user, System.getenv("TRAINER_DB_PASSWORD"));
        try {
            connection.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            connection.setAutoCommit(false);
            return new PostgresStore(connection);
        } catch (SQLException e) {
            try {
                connection.close();
            } catch (SQLException closeError) {
                e.addSuppressed(closeError);
            }
            throw e;
        }
    }

    @Override
    public Scenario scenario(String id) throws IOException, SQLException {
        return find("""
                SELECT scenario_id, title, machine_model, time_norm_sec, pass_score
                FROM trainer.scenarios WHERE scenario_id = ?
                """, row -> new Scenario(row.getString("scenario_id"), row.getString("title"),
                row.getString("machine_model"), row.getString("time_norm_sec"), row.getString("pass_score")), id);
    }

    @Override
    public Attempt attempt(String id) throws IOException, SQLException {
        return find("""
                SELECT attempt_id, order_no, started_at, duration_sec, score, result
                FROM trainer.attempts WHERE attempt_id = ?
                """, row -> new Attempt(row.getString("attempt_id"), row.getString("order_no"),
                row.getObject("started_at", LocalDateTime.class).toString().replace('T', ' '),
                row.getInt("duration_sec"), row.getString("score"), row.getString("result")), id);
    }

    @Override
    public Internship internship(String orderNo) throws IOException, SQLException {
        return find("""
                SELECT order_no, order_date, trainee_id, mentor_id, master_id, scenario_id, machine_no,
                       shifts, conclusion, conclusion_date, completion_date, admission_order_no
                FROM trainer.internships WHERE order_no = ?
                """, row -> new Internship(row.getString("order_no"), row.getString("order_date"),
                row.getString("trainee_id"), row.getString("mentor_id"), row.getString("master_id"),
                row.getString("scenario_id"), row.getString("machine_no"), row.getInt("shifts"),
                row.getString("conclusion"), row.getString("conclusion_date"),
                row.getString("completion_date"), row.getString("admission_order_no")), orderNo);
    }

    @Override
    public Worker worker(String id) throws IOException, SQLException {
        return find("""
                SELECT worker_id, full_name, profession FROM trainer.workers WHERE worker_id = ?
                """, row -> new Worker(row.getString("worker_id"), row.getString("full_name"),
                row.getString("profession")), id);
    }

    @Override
    public ScenarioGraph graph(Scenario scenario) throws IOException, SQLException {
        int scenarioId = number(scenario.id());
        List<Step> steps = query("""
                SELECT step_id, scenario_id, step_no, action
                FROM trainer.steps WHERE scenario_id = ? ORDER BY step_no
                """, row -> new Step(row.getString("step_id"), row.getString("scenario_id"),
                row.getInt("step_no"), row.getString("action")), scenarioId);
        List<Dependency> dependencies = query("""
                SELECT d.step_id, d.required_step_id, d.dangerous,
                       step.scenario_id = required.scenario_id AS same_scenario
                FROM trainer.dependencies AS d
                JOIN trainer.steps AS step ON step.step_id = d.step_id
                JOIN trainer.steps AS required ON required.step_id = d.required_step_id
                WHERE step.scenario_id = ?
                """, row -> {
            requireSameScenario(row, "Зависимость шага " + row.getString("step_id"));
            return new Dependency(row.getString("step_id"), row.getString("required_step_id"),
                    row.getBoolean("dangerous"));
        }, scenarioId);
        return new ScenarioGraph(steps, dependencies);
    }

    @Override
    public List<AttemptAction> actions(String attemptId) throws IOException, SQLException {
        return query("""
                SELECT action.attempt_id, action.seq_no, action.step_id, action.time_sec,
                       step.scenario_id = internship.scenario_id AS same_scenario
                FROM trainer.actions AS action
                JOIN trainer.steps AS step ON step.step_id = action.step_id
                JOIN trainer.attempts AS attempt ON attempt.attempt_id = action.attempt_id
                JOIN trainer.internships AS internship ON internship.order_no = attempt.order_no
                WHERE action.attempt_id = ? ORDER BY action.seq_no
                """, row -> {
            requireSameScenario(row, "Действие " + row.getString("seq_no") + " попытки " + attemptId);
            return new AttemptAction(row.getString("attempt_id"), row.getString("seq_no"),
                    row.getString("step_id"), row.getInt("time_sec"));
        }, number(attemptId));
    }

    @Override
    public Map<String, ErrorKind> errorKinds() throws IOException, SQLException {
        Map<String, ErrorKind> kinds = new HashMap<>();
        for (ErrorKind kind : query("""
                SELECT kind_code, title, penalty, stops_attempt FROM trainer.error_kinds
                """, row -> new ErrorKind(row.getString("kind_code"), row.getString("title"),
                row.getString("penalty"), row.getBoolean("stops_attempt")))) {
            kinds.put(kind.code(), kind);
        }
        for (String code : List.of("ORDER", "SKIP")) {
            if (!kinds.containsKey(code)) {
                throw new IOException("В trainer.error_kinds отсутствует вид ошибки " + code + ".");
            }
        }
        return kinds;
    }

    @Override
    public void save(Attempt attempt, Evaluation evaluation, List<AttemptError> errors)
            throws IOException, SQLException {
        int attemptId = number(attempt.id());
        try (PreparedStatement update = connection.prepareStatement(
                     "UPDATE trainer.attempts SET score = ?, result = ? WHERE attempt_id = ?");
             PreparedStatement delete = connection.prepareStatement(
                     "DELETE FROM trainer.errors WHERE attempt_id = ?");
             PreparedStatement insert = connection.prepareStatement(
                     "INSERT INTO trainer.errors (attempt_id, step_id, kind_code) VALUES (?, ?, ?)")) {
            update.setInt(1, evaluation.score());
            update.setString(2, evaluation.result());
            update.setInt(3, attemptId);
            if (update.executeUpdate() != 1) {
                throw new SQLException("Не удалось обновить попытку " + attemptId + ".");
            }
            delete.setInt(1, attemptId);
            delete.executeUpdate();
            for (AttemptError error : errors) {
                insert.setInt(1, attemptId);
                insert.setInt(2, number(error.stepId()));
                insert.setString(3, error.kindCode());
                insert.addBatch();
            }
            insert.executeBatch();
            connection.commit();
        } catch (IOException | SQLException e) {
            try {
                connection.rollback();
            } catch (SQLException rollbackError) {
                e.addSuppressed(rollbackError);
            }
            throw e;
        }
    }

    @Override
    public String errorKindsSource() {
        return "trainer.error_kinds";
    }

    @Override
    public String protocolDestination() {
        return "PostgreSQL (trainer.attempts и trainer.errors)";
    }

    @Override
    public void close() throws SQLException {
        connection.close();
    }

    private <T> T find(String sql, RowMapper<T> mapper, String id) throws IOException, SQLException {
        List<T> rows = query(sql, mapper, number(id));
        return rows.isEmpty() ? null : rows.getFirst();
    }

    private <T> List<T> query(String sql, RowMapper<T> mapper, int... parameters) throws IOException, SQLException {
        List<T> rows = new ArrayList<>();
        try (PreparedStatement statement = connection.prepareStatement(sql)) {
            for (int i = 0; i < parameters.length; i++) {
                statement.setInt(i + 1, parameters[i]);
            }
            try (ResultSet result = statement.executeQuery()) {
                while (result.next()) {
                    rows.add(mapper.read(result));
                }
            }
        }
        return rows;
    }

    private static int number(String id) throws IOException {
        try {
            return Integer.parseInt(id);
        } catch (NumberFormatException e) {
            throw new IOException("Некорректный числовой идентификатор: " + id, e);
        }
    }

    private static void requireSameScenario(ResultSet row, String subject) throws IOException, SQLException {
        if (!row.getBoolean("same_scenario")) {
            throw new IOException(subject + " ссылается на шаг из другого сценария.");
        }
    }

    @FunctionalInterface
    private interface RowMapper<T> {
        T read(ResultSet row) throws IOException, SQLException;
    }
}
