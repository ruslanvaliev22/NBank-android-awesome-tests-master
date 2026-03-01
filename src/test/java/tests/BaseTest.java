package tests;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;

import config.Config;
import helpers.ApiHelper;
import helpers.ScriptHelper;

public class BaseTest {
    private static final String START_EMULATOR_SCRIPT_NAME = "start-emulator.sh";
    private static final String STOP_EMULATOR_SCRIPT_NAME = "stop-emulator.sh";
    private static final String ANDROID_HOME = "ANDROID_HOME";

    @BeforeAll
    public static void setup() {
        ApiHelper.healthCheck();

        ScriptHelper.putEnvVariable(ANDROID_HOME, Config.getProperty("android.home"));
        ScriptHelper.execute(START_EMULATOR_SCRIPT_NAME);
    }

    @AfterAll
    public static void clean() {
        ScriptHelper.execute(STOP_EMULATOR_SCRIPT_NAME);
    }
}
