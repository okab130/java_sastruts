package com.example.app.service;

import com.example.app.dto.UserForm;
import com.example.app.entity.User;
import com.example.app.repository.UserRepository;
import java.util.Optional;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.then;

/**
 * ユーザーサービスの単体テスト。
 *
 * <p>旧: JUnit 4 + S2Unit に相当。
 * {@code @ExtendWith(MockitoExtension.class)} を使用してモックを注入する。
 */
@ExtendWith(MockitoExtension.class)
@DisplayName("UserServiceImpl テスト")
class UserServiceImplTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @InjectMocks
    private UserServiceImpl userService;

    @Test
    @DisplayName("findById - 存在するIDで正しいユーザーを返す")
    void findById_withExistingId_returnsUser() {
        // given
        User expected = new User("山田太郎", "yamada@example.com", "hashed");
        given(userRepository.findById(1L)).willReturn(Optional.of(expected));

        // when
        User actual = userService.findById(1L);

        // then
        assertThat(actual.getUserName()).isEqualTo("山田太郎");
        assertThat(actual.getEmail()).isEqualTo("yamada@example.com");
    }

    @Test
    @DisplayName("findById - 存在しないIDで例外がスローされる")
    void findById_withNonExistingId_throwsException() {
        // given
        given(userRepository.findById(999L)).willReturn(Optional.empty());

        // when / then
        assertThatThrownBy(() -> userService.findById(999L))
                .isInstanceOf(RuntimeException.class)
                .hasMessageContaining("999");
    }

    @Test
    @DisplayName("create - フォームからユーザーが登録される")
    void create_savesUserWithEncodedPassword() {
        // given
        UserForm form = new UserForm();
        form.setUserName("新規ユーザー");
        form.setEmail("new@example.com");
        form.setPassword("rawPassword");
        form.setDepartment("営業部");

        given(passwordEncoder.encode("rawPassword")).willReturn("encodedPassword");
        given(userRepository.save(any(User.class))).willAnswer(inv -> inv.getArgument(0));

        // when
        userService.create(form);

        // then
        then(passwordEncoder).should().encode("rawPassword");
        then(userRepository).should().save(any(User.class));
    }

    @Test
    @DisplayName("delete - 指定IDのユーザーが削除される")
    void delete_callsRepositoryDeleteById() {
        // when
        userService.delete(1L);

        // then
        then(userRepository).should().deleteById(1L);
    }
}
