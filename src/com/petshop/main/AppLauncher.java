package com.petshop.main;

/**
 * Lớp khởi chạy trung gian (Launcher) không kế thừa javafx.application.Application.
 * Giúp ứng dụng JavaFX chạy ổn định khi đóng gói thành Fat JAR hoặc file thực thi (.exe) qua jpackage
 * mà không gặp lỗi "JavaFX runtime components are missing".
 */
public final class AppLauncher {

    private AppLauncher() {}

    public static void main(String[] args) {
        Main.main(args);
    }
}
