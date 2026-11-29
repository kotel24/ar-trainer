import java.io.IOException;
import java.sql.SQLException;

interface TrainerCommand {
    int run(TrainerStore store, String id) throws IOException, SQLException;
}
