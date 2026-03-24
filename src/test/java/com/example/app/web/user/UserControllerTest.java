package com.example.app.web.user;

import com.example.app.dto.UserForm;
import com.example.app.entity.User;
import com.example.app.service.UserService;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.then;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.flash;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.model;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.view;

/**
 * ユーザーコントローラーの単体テスト（JUnit 5 + Spring Boot Test）。
 *
 * <p>旧: JUnit 4 + SAStruts TestCase に相当。
 *
 * <p>主な変更点:
 * <ul>
 *   <li>{@code @RunWith(JUnit4.class)} → {@code @WebMvcTest}（Spring Boot Test）</li>
 *   <li>{@code @Before} → {@code @BeforeEach}</li>
 *   <li>{@code @Test} パッケージが {@code org.junit.jupiter.api.Test} に変更</li>
 *   <li>MockMvc によるコントローラー単体テスト</li>
 *   <li>CSRF トークンの考慮（{@code csrf()}）</li>
 * </ul>
 */
@WebMvcTest(UserController.class)
@DisplayName("UserController テスト")
class UserControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockBean
    private UserService userService;

    @Test
    @WithMockUser
    @DisplayName("GET /user - ユーザー一覧画面が表示される")
    void index_returnsUserListView() throws Exception {
        // given
        List<User> users = Arrays.asList(
                new User("山田太郎", "yamada@example.com", "hashed"),
                new User("鈴木花子", "suzuki@example.com", "hashed")
        );
        given(userService.findAll()).willReturn(users);

        // when / then
        mockMvc.perform(get("/user"))
                .andExpect(status().isOk())
                .andExpect(view().name("user/index"))
                .andExpect(model().attributeExists("users"))
                .andExpect(model().attributeExists("userForm"));
    }

    @Test
    @WithMockUser
    @DisplayName("POST /user - 有効なフォームでユーザー登録後にリダイレクトされる")
    void create_withValidForm_redirectsToList() throws Exception {
        // when / then
        mockMvc.perform(post("/user")
                        .with(csrf())
                        .param("userName", "テストユーザー")
                        .param("email", "test@example.com")
                        .param("password", "password123")
                        .param("department", "開発部"))
                .andExpect(status().is3xxRedirection())
                .andExpect(redirectedUrl("/user"))
                .andExpect(flash().attributeExists("successMessage"));

        then(userService).should().create(any(UserForm.class));
    }

    @Test
    @WithMockUser
    @DisplayName("POST /user - バリデーションエラー時は入力画面に戻る")
    void create_withInvalidForm_returnsIndexView() throws Exception {
        // when / then (ユーザー名が空)
        mockMvc.perform(post("/user")
                        .with(csrf())
                        .param("userName", "")
                        .param("email", "invalid-email")
                        .param("password", "short"))
                .andExpect(status().isOk())
                .andExpect(view().name("user/index"))
                .andExpect(model().hasErrors())
                .andExpect(model().attributeHasFieldErrors("userForm",
                        "userName", "email", "password"));

        then(userService).shouldHaveNoInteractions();
    }

    @Test
    @WithMockUser
    @DisplayName("POST /user/{id}/delete - ユーザー削除後にリダイレクトされる")
    void delete_redirectsToList() throws Exception {
        // when / then
        mockMvc.perform(post("/user/1/delete")
                        .with(csrf()))
                .andExpect(status().is3xxRedirection())
                .andExpect(redirectedUrl("/user"))
                .andExpect(flash().attributeExists("successMessage"));

        then(userService).should().delete(1L);
    }
}
