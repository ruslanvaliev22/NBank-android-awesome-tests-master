package pages;

import static com.codeborne.selenide.Selenide.$;
import static com.codeborne.selenide.WebDriverRunner.getWebDriver;

import com.codeborne.selenide.Condition;

import org.openqa.selenium.WebElement;

import io.appium.java_client.MobileBy;
import io.qameta.allure.Step;

public class LoginPage {

    private static final String LOGIN_TITLE = "//android.widget.TextView[@text='Login']";
    private static final String USERNAME_INPUT = "//android.widget.EditText[@text='Username']";
    private static final String PASSWORD_INPUT = "//android.widget.EditText[@text='Password']";
    private static final String LOGIN_BUTTON = "//*[@clickable='true'][.//android.widget.TextView[@text='Login']]";

    @Step("Вводим логин: {username}")
    public LoginPage enterUsername(String username){
        WebElement usernameElement = getWebDriver().findElement(MobileBy.xpath(USERNAME_INPUT));
        usernameElement.clear();
        usernameElement.sendKeys(username);
        return this;
    }

    @Step("Вводим пароль: {password}")
    public LoginPage enterPassword(String password){
        WebElement usernameElement = getWebDriver().findElement(MobileBy.xpath(PASSWORD_INPUT));
        usernameElement.clear();
        usernameElement.sendKeys(password);
        return this;
    }

    public AdminPage clickLoginButton(){
        $(MobileBy.xpath(LOGIN_BUTTON)).should(Condition.visible).click();
        return new AdminPage();
    }
}
