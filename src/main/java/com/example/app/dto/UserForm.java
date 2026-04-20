package com.example.app.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/**
 * ユーザー登録・編集フォーム DTO。
 *
 * <p>旧: SAStruts の ActionForm に相当。
 * 変更点:
 * <ul>
 *   <li>{@code ActionForm} の継承が不要になった</li>
 *   <li>旧: {@code @Required}, {@code @MaxLength} → 新: {@code @NotBlank}, {@code @Size}
 *       （Jakarta Bean Validation 3.x）</li>
 *   <li>{@code javax.validation.*} → {@code jakarta.validation.*}</li>
 *   <li>フィールドのアクセス修飾子: {@code public} → {@code private}（getter/setter使用）</li>
 * </ul>
 *
 * <pre>
 * 【旧コード（SAStruts ActionForm）】
 * public class UserForm extends ActionForm {
 *     &#64;Required
 *     &#64;MaxLength(100)
 *     public String userName;
 *
 *     &#64;Required
 *     &#64;Email
 *     public String email;
 * }
 * </pre>
 */
@Getter
@Setter
public class UserForm {

    /** ユーザーID（更新時のみ使用）。 */
    private Long userId;

    /**
     * ユーザー名。
     * 旧: @Required + @MaxLength(100)
     */
    @NotBlank(message = "ユーザー名を入力してください")
    @Size(max = 100, message = "ユーザー名は100文字以内で入力してください")
    private String userName;

    /**
     * メールアドレス。
     * 旧: @Required + @Email (独自バリデーター)
     */
    @NotBlank(message = "メールアドレスを入力してください")
    @Email(message = "メールアドレスの形式が正しくありません")
    @Size(max = 200, message = "メールアドレスは200文字以内で入力してください")
    private String email;

    /** 部署名。 */
    @Size(max = 100, message = "部署名は100文字以内で入力してください")
    private String department;

    /**
     * パスワード（登録時のみ使用）。
     * 旧: @Required + @Minlength(8) + @MaxLength(50)
     *
     * <p>注意: 登録時は必須。更新時は空の場合パスワード変更なしとする場合は
     * バリデーショングループで制御する。
     */
    @NotBlank(message = "パスワードを入力してください")
    @Size(min = 8, max = 50, message = "パスワードは8文字以上50文字以内で入力してください")
    private String password;
}
