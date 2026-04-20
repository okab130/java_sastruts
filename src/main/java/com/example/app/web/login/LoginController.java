package com.example.app.web.login;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * ログイン画面コントローラー。
 *
 * <p>SecurityConfig でカスタムログインページ {@code /login} を指定しているため、
 * 対応する Controller と Thymeleaf テンプレートが必要。
 */
@Controller
public class LoginController {

    @GetMapping("/login")
    public String login() {
        return "login";
    }
}
