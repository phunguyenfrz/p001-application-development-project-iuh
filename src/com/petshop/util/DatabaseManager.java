package com.petshop.util;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.Reader;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;

/**
 * Quản lý kết nối đến cơ sở dữ liệu SQL Server (QLCH_HappyTails) qua TCP/IP.
 * Thứ tự ưu tiên nạp cấu hình kết nối (phục vụ đóng gói và triển khai ứng dụng):
 * 1. Biến môi trường: DB_URL, DB_USER, DB_PASSWORD.
 * 2. Tệp cấu hình ngoài: config/db.properties (hoặc db.properties) đặt cạnh file .exe / .jar.
 * 3. Giá trị mặc định nội bộ (localhost:1433, QLCH_HappyTails, petshop / Petshop@123).
 */
public final class DatabaseManager {

    private static final String DEFAULT_HOST = "localhost";
    private static final String DEFAULT_PORT = "1433";
    private static final String DEFAULT_DB_NAME = "QLCH_HappyTails";
    private static final String DEFAULT_URL =
            "jdbc:sqlserver://localhost:1433;databaseName=QLCH_HappyTails;encrypt=true;trustServerCertificate=true";
    private static final String DEFAULT_USER = "petshop";
    private static final String DEFAULT_PASSWORD = "Petshop@123";

    private static volatile HikariDataSource dataSource;

    static {
        Runtime.getRuntime().addShutdownHook(new Thread(DatabaseManager::closePool, "hikari-shutdown-hook"));
    }

    private DatabaseManager() {}

    /**
     * Xác định thư mục gốc chứa ứng dụng (tương thích khi chạy từ IDE, Fat JAR hoặc file .exe của jpackage).
     */
    public static Path layThuMucUngDung() {
        String appPath = System.getProperty("jpackage.app-path");
        if (appPath != null && !appPath.isBlank()) {
            try {
                Path exePath = Paths.get(appPath).toAbsolutePath();
                if (exePath.getParent() != null) {
                    return exePath.getParent();
                }
            } catch (Exception ignored) {}
        }

        try {
            URI codeUri = DatabaseManager.class.getProtectionDomain().getCodeSource().getLocation().toURI();
            Path codePath = Paths.get(codeUri).toAbsolutePath();
            if (Files.isRegularFile(codePath) && codePath.getParent() != null) {
                Path parent = codePath.getParent();
                // Nếu JAR nằm trong thư mục con "app" của jpackage thì thư mục gốc là cấp cha của "app"
                if ("app".equalsIgnoreCase(String.valueOf(parent.getFileName())) && parent.getParent() != null) {
                    return parent.getParent();
                }
                // Nếu JAR nằm trong "target" khi dev thì giữ nguyên thư mục làm việc hiện tại
                if (!"target".equalsIgnoreCase(String.valueOf(parent.getFileName()))) {
                    return parent;
                }
            }
        } catch (Exception ignored) {}

        return Paths.get("").toAbsolutePath();
    }

    private static Properties docCauHinhNgoai() {
        Properties props = new Properties();
        Path appDir = layThuMucUngDung();
        Path cwd = Paths.get("").toAbsolutePath();

        List<Path> danhSachUngVien = new ArrayList<>();
        danhSachUngVien.add(appDir.resolve("config").resolve("db.properties"));
        danhSachUngVien.add(appDir.resolve("db.properties"));
        if (!cwd.equals(appDir)) {
            danhSachUngVien.add(cwd.resolve("config").resolve("db.properties"));
            danhSachUngVien.add(cwd.resolve("db.properties"));
        }

        for (Path p : danhSachUngVien) {
            if (Files.isRegularFile(p)) {
                try (InputStream in = Files.newInputStream(p);
                     Reader reader = new InputStreamReader(in, StandardCharsets.UTF_8)) {
                    props.load(reader);
                    break;
                } catch (Exception ignored) {}
            }
        }
        return props;
    }

    private static String layGiaTri(String envKey, Properties props, String propKey, String fallback) {
        String envVal = System.getenv(envKey);
        if (envVal != null && !envVal.isBlank()) {
            return envVal.trim();
        }
        if (props != null) {
            String propVal = props.getProperty(propKey);
            if (propVal != null && !propVal.isBlank()) {
                return propVal.trim();
            }
        }
        return fallback;
    }

    private static String xayDungJdbcUrl(Properties props) {
        String envUrl = System.getenv("DB_URL");
        if (envUrl != null && !envUrl.isBlank()) {
            return envUrl.trim();
        }
        if (props != null) {
            String directUrl = props.getProperty("db.url");
            if (directUrl != null && !directUrl.isBlank()) {
                return directUrl.trim();
            }
            if (!props.isEmpty()) {
                String host = layGiaTri("", props, "db.host", DEFAULT_HOST);
                String port = layGiaTri("", props, "db.port", DEFAULT_PORT);
                String instance = props.getProperty("db.instance", "").trim();
                String dbName = layGiaTri("", props, "db.name", DEFAULT_DB_NAME);
                String encrypt = layGiaTri("", props, "db.encrypt", "true");
                String trustCert = layGiaTri("", props, "db.trustServerCertificate", "true");

                StringBuilder sb = new StringBuilder("jdbc:sqlserver://").append(host);
                if (!instance.isEmpty()) {
                    sb.append("\\").append(instance);
                }
                if (!port.isEmpty()) {
                    sb.append(":").append(port);
                }
                sb.append(";databaseName=").append(dbName)
                  .append(";encrypt=").append(encrypt)
                  .append(";trustServerCertificate=").append(trustCert);
                return sb.toString();
            }
        }
        return DEFAULT_URL;
    }

    private static HikariDataSource getDataSource() {
        HikariDataSource ds = dataSource;
        if (ds == null || ds.isClosed()) {
            synchronized (DatabaseManager.class) {
                ds = dataSource;
                if (ds == null || ds.isClosed()) {
                    Properties props = docCauHinhNgoai();
                    String jdbcUrl = xayDungJdbcUrl(props);
                    String username = layGiaTri("DB_USER", props, "db.user", DEFAULT_USER);
                    String password = layGiaTri("DB_PASSWORD", props, "db.password", DEFAULT_PASSWORD);

                    HikariConfig config = new HikariConfig();
                    config.setPoolName("HappyTails-HikariPool");
                    config.setJdbcUrl(jdbcUrl);
                    config.setUsername(username);
                    config.setPassword(password);

                    config.setMaximumPoolSize(10);
                    config.setMinimumIdle(2);
                    config.setConnectionTimeout(5_000);
                    config.setIdleTimeout(300_000);
                    config.setMaxLifetime(1_800_000);
                    config.setInitializationFailTimeout(-1);

                    // Bật bộ đệm PreparedStatement trong mssql-jdbc driver
                    config.addDataSourceProperty("disableStatementPooling", "false");
                    config.addDataSourceProperty("statementPoolingCacheSize", "30");

                    ds = new HikariDataSource(config);
                    dataSource = ds;
                }
            }
        }
        return ds;
    }

    /**
     * Mượn một Connection từ Connection Pool.
     * Gọi trong try-with-resources để tự động trả kết nối về Pool.
     */
    public static Connection getConnection() throws SQLException {
        return getDataSource().getConnection();
    }

    private static synchronized void closePool() {
        if (dataSource != null && !dataSource.isClosed()) {
            dataSource.close();
            dataSource = null;
        }
    }
}
