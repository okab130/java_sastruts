package com.example.app.repository;

import com.example.app.entity.User;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

/**
 * ユーザーリポジトリ（Spring Data JPA）。
 *
 * <p>旧: SAStruts の UserDao インターフェース（S2Dao）に相当。
 *
 * <pre>
 * 【旧コード（S2Dao の UserDao）】
 * public interface UserDao extends Dao {
 *     &#64;SQL("SELECT * FROM USERS WHERE ENABLED = 1 ORDER BY USER_NAME")
 *     List&lt;User&gt; findAll();
 *
 *     &#64;SQL("SELECT * FROM USERS WHERE USER_ID = /*userId*&#47;0")
 *     User findById(Long userId);
 *
 *     &#64;SQL("SELECT * FROM USERS WHERE EMAIL = /*email*&#47;''")
 *     User findByEmail(String email);
 * }
 * </pre>
 *
 * <p>主な変更点:
 * <ul>
 *   <li>{@code extends Dao} → {@code extends JpaRepository}</li>
 *   <li>基本CRUD（findById, save, deleteById 等）は自動生成される</li>
 *   <li>カスタムクエリは {@code @Query} アノテーションで JPQL/ネイティブSQL を記述</li>
 *   <li>S2Dao の {@code /*コメント&#42;/} 記法 → JPQL の {@code :paramName} 記法</li>
 * </ul>
 */
@Repository
public interface UserRepository extends JpaRepository<User, Long> {

    /**
     * メールアドレスでユーザーを検索する。
     * 旧: {@code @SQL("SELECT * FROM USERS WHERE EMAIL = /*email*&#47;''")}
     * Spring Data JPA ではメソッド名から自動的にクエリが生成される。
     */
    Optional<User> findByEmail(String email);

    /**
     * 有効なユーザーをユーザー名でソートして全件取得する。
     * 旧: {@code @SQL("SELECT * FROM USERS WHERE ENABLED = 1 ORDER BY USER_NAME")}
     */
    @Query("SELECT u FROM User u WHERE u.enabled = true ORDER BY u.userName")
    List<User> findAllActiveUsers();

    /**
     * 部署でユーザーを検索する。
     * 旧: {@code @SQL("SELECT * FROM USERS WHERE DEPARTMENT = /*department*&#47;''")}
     */
    List<User> findByDepartmentOrderByUserName(String department);

    /**
     * ユーザー名のあいまい検索。
     * 旧: {@code @SQL("SELECT * FROM USERS WHERE USER_NAME LIKE /*name*&#47;'' ESCAPE '\\'")}
     */
    @Query("SELECT u FROM User u WHERE u.userName LIKE :name ESCAPE '\\'")
    List<User> searchByUserName(@Param("name") String name);

    /**
     * ネイティブSQL（Oracle固有の構文を使う場合）。
     * 旧: S2Dao の SQLファイル（UserDao_findWithPaging.sql）に相当。
     *
     * <p>Oracle 21c 推奨: ROWNUMではなくFETCH FIRST/OFFSET FETCHを使用。
     */
    @Query(value = """
            SELECT * FROM MYAPP.USERS
            WHERE ENABLED = 1
            ORDER BY USER_NAME
            OFFSET :offset ROWS FETCH FIRST :limit ROWS ONLY
            """, nativeQuery = true)
    List<User> findWithPaging(@Param("offset") int offset, @Param("limit") int limit);
}
