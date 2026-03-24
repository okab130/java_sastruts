package com.example.app;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.boot.web.servlet.support.SpringBootServletInitializer;

/**
 * アプリケーションエントリポイント。
 *
 * <p>外部Tomcat（10.x）へのWARデプロイと、組み込みTomcatによる直接起動の両方に対応。
 * 旧: web.xml + Seasar2の設定ファイル（app.dicon）に相当。
 */
@SpringBootApplication
public class MyApplication extends SpringBootServletInitializer {

    /** 外部Tomcatへのデプロイ時にSpringBootServletInitializerから呼ばれる。 */
    @Override
    protected SpringApplicationBuilder configure(SpringApplicationBuilder application) {
        return application.sources(MyApplication.class);
    }

    /** 組み込みTomcatで直接起動する場合のエントリポイント。 */
    public static void main(String[] args) {
        SpringApplication.run(MyApplication.class, args);
    }
}
