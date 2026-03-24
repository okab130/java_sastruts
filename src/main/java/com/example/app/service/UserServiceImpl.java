package com.example.app.service;

import com.example.app.dto.UserForm;
import com.example.app.entity.User;
import com.example.app.repository.UserRepository;
import java.time.LocalDateTime;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * ユーザーサービス実装クラス。
 *
 * <p>旧: SAStruts の UserServiceImpl クラスに相当。
 *
 * <p>主な変更点:
 * <ul>
 *   <li>{@code @Resource}（Seasar2）→ コンストラクタインジェクション（{@code @RequiredArgsConstructor}）</li>
 *   <li>トランザクション管理: Seasar2 の自動トランザクション → {@code @Transactional}</li>
 *   <li>dicon 登録 → {@code @Service} アノテーション</li>
 * </ul>
 */
@Service
@RequiredArgsConstructor
public class UserServiceImpl implements UserService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    @Transactional(readOnly = true)
    public List<User> findAll() {
        return userRepository.findAll();
    }

    @Override
    @Transactional(readOnly = true)
    public User findById(Long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new RuntimeException("ユーザーが見つかりません: " + userId));
    }

    @Override
    @Transactional
    public void create(UserForm form) {
        User user = new User(
                form.getUserName(),
                form.getEmail(),
                passwordEncoder.encode(form.getPassword())
        );
        user.setDepartment(form.getDepartment());
        userRepository.save(user);
    }

    @Override
    @Transactional
    public void update(UserForm form) {
        User user = findById(form.getUserId());
        user.setUserName(form.getUserName());
        user.setEmail(form.getEmail());
        user.setDepartment(form.getDepartment());
        user.setUpdatedAt(LocalDateTime.now());
        userRepository.save(user);
    }

    @Override
    @Transactional
    public void delete(Long userId) {
        userRepository.deleteById(userId);
    }

    @Override
    public UserForm toForm(User user) {
        UserForm form = new UserForm();
        form.setUserId(user.getUserId());
        form.setUserName(user.getUserName());
        form.setEmail(user.getEmail());
        form.setDepartment(user.getDepartment());
        return form;
    }
}
