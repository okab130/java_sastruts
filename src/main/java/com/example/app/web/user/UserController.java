package com.example.app.web.user;

import com.example.app.dto.UserForm;
import com.example.app.entity.User;
import com.example.app.service.UserService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

/**
 * ユーザー管理コントローラー。
 *
 * <p>旧: SAStruts の UserAction クラスに相当。
 *
 * <pre>
 * 【旧コード（SAStruts UserAction）】
 * &#64;Component
 * public class UserAction {
 *     public UserForm userForm;
 *
 *     &#64;Resource
 *     private UserService userService;
 *
 *     &#64;Execute(validator = false)
 *     public String index() {
 *         userForm.users = userService.findAll();
 *         return "user/index.jsp";
 *     }
 *
 *     &#64;Execute(validator = true, input = "index.jsp")
 *     public String create() {
 *         userService.create(userForm);
 *         return "redirect:/user/";
 *     }
 * }
 * </pre>
 *
 * <p>主な変更点:
 * <ul>
 *   <li>{@code @Component} → {@code @Controller}</li>
 *   <li>{@code @Execute(validator=false)} → {@code @GetMapping}</li>
 *   <li>{@code @Execute(validator=true, input=...)} → {@code @PostMapping} + {@code @Valid}</li>
 *   <li>{@code @Resource}（Seasar2）→ {@code @Autowired}（Spring）または {@code @RequiredArgsConstructor}</li>
 *   <li>フォームオブジェクトをメソッド引数で受け取る方式に変更</li>
 *   <li>リダイレクトは "redirect:" プレフィックスを使用</li>
 * </ul>
 */
@Controller
@RequestMapping("/user")
@RequiredArgsConstructor
public class UserController {

    private final UserService userService;

    /**
     * ユーザー一覧画面を表示する。
     * 旧: {@code @Execute(validator = false)} の index() メソッドに相当。
     */
    @GetMapping
    public String index(Model model) {
        List<User> users = userService.findAll();
        model.addAttribute("users", users);
        model.addAttribute("userForm", new UserForm());
        return "user/index";
    }

    /**
     * ユーザー詳細画面を表示する。
     * 旧: {@code @Execute(validator = false)} の detail() メソッドに相当。
     */
    @GetMapping("/{userId}")
    public String detail(@PathVariable Long userId, Model model) {
        User user = userService.findById(userId);
        model.addAttribute("user", user);
        return "user/detail";
    }

    /**
     * ユーザー編集画面を表示する。
     * 旧: {@code @Execute(validator = false)} の edit() メソッドに相当。
     */
    @GetMapping("/{userId}/edit")
    public String edit(@PathVariable Long userId, Model model) {
        User user = userService.findById(userId);
        UserForm form = userService.toForm(user);
        model.addAttribute("userForm", form);
        return "user/edit";
    }

    /**
     * ユーザーを登録する。
     * 旧: {@code @Execute(validator = true, input = "index.jsp")} の create() に相当。
     *
     * <p>バリデーションエラー時は入力画面に戻る（{@link BindingResult} でエラーを確認）。
     */
    @PostMapping
    public String create(@Valid @ModelAttribute UserForm userForm,
                         BindingResult result,
                         Model model,
                         RedirectAttributes redirectAttributes) {
        if (result.hasErrors()) {
            model.addAttribute("users", userService.findAll());
            return "user/index";
        }
        userService.create(userForm);
        redirectAttributes.addFlashAttribute("successMessage", "ユーザーを登録しました");
        return "redirect:/user";
    }

    /**
     * ユーザー情報を更新する。
     * 旧: {@code @Execute(validator = true, input = "edit.jsp")} の update() に相当。
     */
    @PostMapping("/{userId}/edit")
    public String update(@PathVariable Long userId,
                         @Valid @ModelAttribute UserForm userForm,
                         BindingResult result,
                         RedirectAttributes redirectAttributes) {
        if (result.hasErrors()) {
            return "user/edit";
        }
        userForm.setUserId(userId);
        userService.update(userForm);
        redirectAttributes.addFlashAttribute("successMessage", "ユーザー情報を更新しました");
        return "redirect:/user/" + userId;
    }

    /**
     * ユーザーを削除する。
     * 旧: {@code @Execute(validator = false)} の delete() に相当。
     */
    @PostMapping("/{userId}/delete")
    public String delete(@PathVariable Long userId, RedirectAttributes redirectAttributes) {
        userService.delete(userId);
        redirectAttributes.addFlashAttribute("successMessage", "ユーザーを削除しました");
        return "redirect:/user";
    }
}
