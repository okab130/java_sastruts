package com.example.app.service;

import com.example.app.dto.UserForm;
import com.example.app.entity.User;
import java.util.List;

/**
 * ユーザーサービスインターフェース。
 *
 * <p>旧: SAStruts の UserService インターフェースに相当。
 * Seasar2 では dicon ファイルで実装クラスを DI していたが、
 * Spring では {@code @Service} アノテーションで自動登録される。
 */
public interface UserService {
    List<User> findAll();
    User findById(Long userId);
    void create(UserForm form);
    void update(UserForm form);
    void delete(Long userId);
    UserForm toForm(User user);
}
