import java.io.IOException;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

interface TrainerStore extends AutoCloseable {
    Scenario scenario(String id) throws IOException, SQLException;

    Attempt attempt(String id) throws IOException, SQLException;

    Internship internship(String orderNo) throws IOException, SQLException;

    Worker worker(String id) throws IOException, SQLException;

    ScenarioGraph graph(Scenario scenario) throws IOException, SQLException;

    List<AttemptAction> actions(String attemptId) throws IOException, SQLException;

    Map<String, ErrorKind> errorKinds() throws IOException, SQLException;

    void save(Attempt attempt, Evaluation evaluation, List<AttemptError> errors) throws IOException, SQLException;

    String errorKindsSource();

    String protocolDestination();

    @Override
    default void close() throws SQLException {}
}
