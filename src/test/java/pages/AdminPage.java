package pages;

import static com.codeborne.selenide.Selenide.$;

import com.codeborne.selenide.Condition;

import io.appium.java_client.MobileBy;

public class AdminPage {
    private static final String LOGIN_TITLE = "//android.widget.TextView[@text='Admin Panel']";

    public AdminPage checkAdminPanelLoaded(){
        $(MobileBy.xpath(LOGIN_TITLE)).should(Condition.visible).click();
        return this;
    }
}
