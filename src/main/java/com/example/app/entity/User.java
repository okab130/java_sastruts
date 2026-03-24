package com.example.app.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.SequenceGenerator;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * ユーザーエンティティ。
 *
 * <p>旧: SAStruts の Entity クラス（@Entity アノテーション使用）に相当。
 * 変更点:
 * <ul>
 *   <li>{@code javax.persistence.*} → {@code jakarta.persistence.*}（Java EE → Jakarta EE）</li>
 *   <li>{@code java.util.Date} → {@code java.time.LocalDateTime}（Java 8+ 推奨）</li>
 *   <li>Oracle 21c のシーケンス定義を使用</li>
 * </ul>
 */
@Entity
@Table(name = "USERS", schema = "MYAPP")
@Getter
@Setter
@NoArgsConstructor
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.SEQUENCE, generator = "users_seq")
    @SequenceGenerator(name = "users_seq", sequenceName = "MYAPP.USERS_SEQ",
                       allocationSize = 1)
    @Column(name = "USER_ID")
    private Long userId;

    @Column(name = "USER_NAME", nullable = false, length = 100)
    private String userName;

    @Column(name = "EMAIL", nullable = false, length = 200, unique = true)
    private String email;

    @Column(name = "PASSWORD_HASH", nullable = false, length = 255)
    private String passwordHash;

    @Column(name = "DEPARTMENT", length = 100)
    private String department;

    @Column(name = "ENABLED", nullable = false)
    private Boolean enabled = true;

    @Column(name = "CREATED_AT", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "UPDATED_AT", nullable = false)
    private LocalDateTime updatedAt;

    public User(String userName, String email, String passwordHash) {
        this.userName = userName;
        this.email = email;
        this.passwordHash = passwordHash;
        this.createdAt = LocalDateTime.now();
        this.updatedAt = LocalDateTime.now();
    }
}
