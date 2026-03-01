package helpers;

import static io.qameta.allure.Allure.step;

import java.io.BufferedReader;
import java.io.File;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.file.Paths;

public class ScriptHelper {

    public static void execute(String scriptName) {
        step("Run script with name: " + scriptName, ()-> {
            ProcessBuilder processBuilder;
            String os = System.getProperty("os.name").toLowerCase();

            if (os.contains("win")) {
                // Windows: запускаем через Git Bash
                String bashPath = findGitBashPath(); // метод для поиска bash
                processBuilder = new ProcessBuilder(
                        bashPath,
                        "-c",
                        "./" + scriptName
                );
                System.out.println("🪟 Windows detected, using Git Bash: " + bashPath);
            } else if (os.contains("mac")) {
                // MacOS: запускаем через /bin/bash
                processBuilder = new ProcessBuilder(
                        "/bin/bash",
                        "-c",
                        "./" + scriptName
                );
                System.out.println("🍏 MacOS detected, using /bin/bash");
            } else if (os.contains("nix") || os.contains("nux") || os.contains("aix")) {
                // Linux: запускаем напрямую (скрипт должен быть исполняемым)
                processBuilder = new ProcessBuilder("./" + scriptName);
                System.out.println("🐧 Linux detected, running script directly");
            } else {
                throw new RuntimeException("Unsupported operating system: " + os);
            }

            processBuilder.directory(new File(System.getProperty("user.dir")));

            //для логирования
            processBuilder.inheritIO();

            Process process = processBuilder.start();
            int exitCode = process.waitFor();

            if (exitCode != 0) {
                throw new RuntimeException("Failed to execute script with name: " + scriptName
                + ", exit code: " + exitCode);
            }
        });
    }

    private static String findGitBashPath() {
        // Стандартные пути установки Git Bash
        String[] possiblePaths = {
                "C:\\Program Files\\Git\\bin\\bash.exe",
                "C:\\Program Files (x86)\\Git\\bin\\bash.exe",
                "D:\\Program Files\\Git\\bin\\bash.exe",
                System.getenv("USERPROFILE") + "\\AppData\\Local\\Programs\\Git\\bin\\bash.exe"
        };

        for (String path : possiblePaths) {
            if (new File(path).exists()) {
                return path;
            }
        }

        // Если не нашли, пробуем найти через where
        try {
            Process process = Runtime.getRuntime().exec("where bash");
            BufferedReader reader = new BufferedReader(new InputStreamReader(process.getInputStream()));
            String line = reader.readLine();
            if (line != null && !line.isEmpty()) {
                return line.trim();
            }
        } catch (IOException e) {
            // игнор
        }

        throw new RuntimeException("Git Bash not found. Please install Git for Windows.");
    }

    public static void putEnvVariable(String name, String value) {
        step("Set env variable: " + name + "=" + value, () -> {
            ProcessBuilder processBuilder = new ProcessBuilder();
            processBuilder.environment().put(name, value);
        });
    }
}
