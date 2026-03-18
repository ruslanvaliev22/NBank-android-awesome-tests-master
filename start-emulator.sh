#!/bin/bash

# Script to start Android emulator
# Usage: ./start-emulator.sh [AVD_NAME]

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default AVD name
DEFAULT_AVD="Pixel_5"

# Get AVD name from parameter or use default
AVD_NAME=${1:-$DEFAULT_AVD}

echo -e "${YELLOW}🚀 Starting Android Emulator...${NC}"
echo -e "${YELLOW}AVD: ${AVD_NAME}${NC}"

# Определяем пользователя (работает и на Windows, и на Linux/Mac)
if [ -z "$USER" ]; then
    if [ -n "$USERNAME" ]; then
        USER="$USERNAME"
    else
        USER=$(whoami)
    fi
fi

# Определяем ОС и устанавливаем путь к Android SDK
if [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]] || [[ "$OSTYPE" == "win32" ]]; then
    # Windows (Git Bash)
    POSSIBLE_PATHS=(
        "/d/Users/$USER/AppData/Local/Android/Sdk"
        "/c/Users/$USER/AppData/Local/Android/Sdk"
        "/c/Users/$USER/Android/Sdk"
    )
elif [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    POSSIBLE_PATHS=(
        "$HOME/Library/Android/sdk"
    )
else
    # Linux
    POSSIBLE_PATHS=(
        "$HOME/Android/Sdk"
    )
fi

# Ищем существующий путь к SDK
ANDROID_HOME=""
for path in "${POSSIBLE_PATHS[@]}"; do
    if [ -d "$path" ]; then
        export ANDROID_HOME="$path"
        echo -e "${GREEN}✅ Found Android SDK at: $ANDROID_HOME${NC}"
        break
    fi
done

if [ -z "$ANDROID_HOME" ]; then
    echo -e "${RED}❌ Android SDK not found in any standard location${NC}"
    echo "Please set ANDROID_HOME manually"
    exit 1
fi

echo -e "${YELLOW}ANDROID_HOME: ${ANDROID_HOME}${NC}"

# Check if emulator executable exists
if [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]] || [[ "$OSTYPE" == "win32" ]]; then
    EMULATOR_PATH="$ANDROID_HOME/emulator/emulator.exe"
else
    EMULATOR_PATH="$ANDROID_HOME/emulator/emulator"
fi

if [ ! -f "$EMULATOR_PATH" ]; then
    echo -e "${RED}❌ Emulator executable not found at: $EMULATOR_PATH${NC}"
    echo "Please check your Android SDK installation"
    exit 1
fi

# Получаем список запущенных эмуляторов
RUNNING_EMULATORS=$(adb devices | grep "emulator" | wc -l)

if [ "$RUNNING_EMULATORS" -gt 0 ]; then
    echo -e "${YELLOW}⚠️  Emulator(s) are already running${NC}"
    adb devices

    # Спрашиваем, нужно ли остановить
    read -p "Stop all emulators before starting new one? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        for device in $(adb devices | grep "emulator" | awk '{print $1}'); do
            echo -e "${YELLOW}Stopping $device...${NC}"
            adb -s "$device" emu kill
        done
        sleep 5
    else
        exit 0
    fi
fi

# List available AVDs
echo -e "${YELLOW}📱 Available AVDs:${NC}"
"$EMULATOR_PATH" -list-avds

# Check if specified AVD exists
if ! "$EMULATOR_PATH" -list-avds | grep -q "^$AVD_NAME$"; then
    echo -e "${RED}❌ AVD '$AVD_NAME' not found${NC}"
    echo "Available AVDs:"
    "$EMULATOR_PATH" -list-avds
    exit 1
fi

# Start the emulator
echo -e "${GREEN}▶️  Starting emulator: $AVD_NAME${NC}"
"$EMULATOR_PATH" -avd "$AVD_NAME" -no-audio -no-boot-anim -no-snapshot-save -no-snapshot -wipe-data &

# Wait for emulator to start and get its serial
echo -e "${YELLOW}⏳ Waiting for emulator to start...${NC}"
MAX_WAIT=120
WAIT_TIME=0
EMULATOR_SERIAL=""

while [ $WAIT_TIME -lt $MAX_WAIT ] && [ -z "$EMULATOR_SERIAL" ]; do
    sleep 5
    WAIT_TIME=$((WAIT_TIME + 5))

    # Получаем серийный номер нового эмулятора
    EMULATOR_SERIAL=$(adb devices | grep "emulator" | grep -v "device" | tail -1 | awk '{print $1}')

    if [ -n "$EMULATOR_SERIAL" ]; then
        echo -e "${GREEN}✅ Emulator started with serial: $EMULATOR_SERIAL${NC}"
    else
        echo -e "${YELLOW}⏳ Still waiting... (${WAIT_TIME}s)${NC}"
    fi
done

if [ -z "$EMULATOR_SERIAL" ]; then
    echo -e "${RED}❌ Emulator failed to start within ${MAX_WAIT} seconds${NC}"
    exit 1
fi

# Wait for boot completion
echo -e "${YELLOW}⏳ Waiting for emulator to fully boot...${NC}"
BOOT_TIMEOUT=300
BOOT_WAIT=0

while [ $BOOT_WAIT -lt $BOOT_TIMEOUT ]; do
    BOOT_STATUS=$(adb -s "$EMULATOR_SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
    if [ "$BOOT_STATUS" == "1" ]; then
        echo -e "${GREEN}✅ Emulator fully booted${NC}"
        break
    fi
    sleep 5
    BOOT_WAIT=$((BOOT_WAIT + 5))
    echo -e "${YELLOW}⏳ Waiting for boot... (${BOOT_WAIT}s)${NC}"
done

# Install Appium Settings APK
SETTINGS_APK="$HOME/.appium/node_modules/appium-uiautomator2-driver/node_modules/io.appium.settings/apks/settings_apk-debug.apk"

if [ -f "$SETTINGS_APK" ]; then
    echo -e "${YELLOW}📦 Installing Appium Settings APK...${NC}"
    adb -s "$EMULATOR_SERIAL" install -r "$SETTINGS_APK"

    if [ $? -eq 0 ]; then
        echo -e "${YELLOW}🔑 Granting permissions...${NC}"
        adb -s "$EMULATOR_SERIAL" shell pm grant io.appium.settings android.permission.WRITE_SECURE_SETTINGS
        adb -s "$EMULATOR_SERIAL" shell pm grant io.appium.settings android.permission.SET_ANIMATION_SCALE
        adb -s "$EMULATOR_SERIAL" shell pm grant io.appium.settings android.permission.CHANGE_CONFIGURATION
        adb -s "$EMULATOR_SERIAL" shell pm grant io.appium.settings android.permission.ACCESS_FINE_LOCATION
        echo -e "${GREEN}✅ Appium Settings installed and permissions granted${NC}"
    else
        echo -e "${RED}❌ Failed to install Appium Settings APK${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  Appium Settings APK not found at: $SETTINGS_APK${NC}"
    echo "Will continue without it, but some tests may fail"
fi

# ====== УСТАНОВКА ТЕСТОВОГО ПРИЛОЖЕНИЯ ======
echo -e "${YELLOW}📦 Installing test application...${NC}"

# Путь к вашему APK
APP_PATH="/c/Users/valie/Downloads/NBank-android-awesome-tests-master/app-release.apk"

# Проверяем существование файла
if [ ! -f "$APP_PATH" ]; then
    echo -e "${RED}❌ APK file not found at: $APP_PATH${NC}"
    echo "Trying alternative path..."
    APP_PATH="/d/Users/valie/Downloads/NBank-android-awesome-tests-master/app-release.apk"
fi

if [ -f "$APP_PATH" ]; then
    echo -e "${YELLOW}📱 Found APK at: $APP_PATH${NC}"
    echo -e "${YELLOW}📦 Installing with force flags...${NC}"

    # Принудительное удаление старой версии
    echo "Removing old version..."
    adb -s "$EMULATOR_SERIAL" uninstall com.nobugsbank

    # Установка с максимальными флагами
    echo "Installing with -r -t -d flags..."
    adb -s "$EMULATOR_SERIAL" install -r -t -d "$APP_PATH"

    INSTALL_RESULT=$?
    if [ $INSTALL_RESULT -eq 0 ]; then
        echo -e "${GREEN}✅ Application installed successfully!${NC}"

        # Проверка установки
        echo "Verifying installation..."
        PACKAGE_CHECK=$(adb -s "$EMULATOR_SERIAL" shell pm list packages | grep com.nobugsbank)
        if [ -n "$PACKAGE_CHECK" ]; then
            echo -e "${GREEN}✅ Package com.nobugsbank is installed${NC}"
        else
            echo -e "${RED}❌ Package not found after installation${NC}"
        fi
    else
        echo -e "${RED}❌ Failed to install application${NC}"
        echo "Trying without -t flag..."
        adb -s "$EMULATOR_SERIAL" install -r -d "$APP_PATH"

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ Application installed with -r -d flags!${NC}"
        else
            echo -e "${RED}❌ All installation attempts failed${NC}"
            echo "Try manual installation:"
            echo "adb -s $EMULATOR_SERIAL install -r -d \"$APP_PATH\""
        fi
    fi
else
    echo -e "${RED}❌ APK file not found at any location!${NC}"
    echo "Please check the path: /c/Users/valie/Downloads/NBank-android-awesome-tests-master/app-release.apk"
    echo "Or: /d/Users/valie/Downloads/NBank-android-awesome-tests-master/app-release.apk"
fi
# ====== КОНЕЦ УСТАНОВКИ ПРИЛОЖЕНИЯ ======

echo -e "${GREEN}✅ Emulator start process completed!${NC}"
adb devices