import java.io.IOException;
import java.nio.file.Path;
import java.sql.SQLException;
import java.util.Map;

public class Trainer {
    public static void main(String[] args) {
        Map<String, TrainerCommand> commands = Map.of("demo", new DemoCommand(), "check", new CheckCommand());
        if (args.length != 3 || !commands.containsKey(args[0])) {
            System.out.println("Использование:");
            System.out.println("  java -cp out Trainer demo <каталог данных> <номер сценария>");
            System.out.println("  java -cp out Trainer check <каталог данных> <номер попытки>");
            System.out.println("  java -cp \"out:<pgJDBC.jar>\" Trainer demo postgres <номер сценария>");
            System.out.println("  java -cp \"out:<pgJDBC.jar>\" Trainer check postgres <номер попытки>");
            return;
        }
        int status;
        try (TrainerStore store = "postgres".equals(args[1]) ? PostgresStore.connect()
                : new CsvStore(Path.of(args[1]))) {
            status = commands.get(args[0]).run(store, args[2]);
        } catch (IOException e) {
            System.err.println(e.getMessage());
            status = 1;
        } catch (SQLException e) {
            System.err.println("Ошибка PostgreSQL: " + e.getMessage());
            status = 1;
        }
        if (status != 0) {
            System.exit(status);
        }
    }
}
