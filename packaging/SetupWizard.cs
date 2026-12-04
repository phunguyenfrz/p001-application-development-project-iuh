using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly: AssemblyTitle("Happy Tails PetShop Setup")]
[assembly: AssemblyProduct("Happy Tails PetShop")]
[assembly: AssemblyCompany("IUH - Nhom 01 DHKTPM20B")]
[assembly: AssemblyVersion("1.0.0.0")]

namespace HappyTailsInstaller
{
    public class SetupForm : Form
    {
        private TextBox txtDir;
        private Button btnBrowse;
        private CheckBox chkDesktop;
        private CheckBox chkStartMenu;
        private CheckBox chkLaunch;
        private ProgressBar progressBar;
        private Label lblStatus;
        private Button btnInstall;
        private Button btnCancel;

        public SetupForm()
        {
            Text = "Cài đặt Happy Tails PetShop v1.0.0";
            Size = new Size(540, 370);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Color.White;
            Font = new Font("Segoe UI", 9.5F, FontStyle.Regular);

            try
            {
                Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch { }

            Panel header = new Panel
            {
                Dock = DockStyle.Top,
                Height = 76,
                BackColor = Color.FromArgb(15, 23, 42)
            };

            Label lblTitle = new Label
            {
                Text = "HỆ THỐNG QUẢN LÝ CỬA HÀNG THÚ CƯNG HAPPY TAILS",
                ForeColor = Color.White,
                Font = new Font("Segoe UI", 11.5F, FontStyle.Bold),
                AutoSize = true,
                Location = new Point(20, 16)
            };

            Label lblSub = new Label
            {
                Text = "Trình cài đặt tự động kèm nền tảng Java Runtime 17 & thư viện đầy đủ",
                ForeColor = Color.FromArgb(148, 163, 184),
                Font = new Font("Segoe UI", 9F, FontStyle.Regular),
                AutoSize = true,
                Location = new Point(20, 44)
            };
            header.Controls.Add(lblTitle);
            header.Controls.Add(lblSub);

            Label lblDir = new Label
            {
                Text = "Thư mục cài đặt ứng dụng:",
                Location = new Point(22, 94),
                AutoSize = true,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold)
            };

            string defaultPath = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Programs", "HappyTails");

            txtDir = new TextBox
            {
                Text = defaultPath,
                Location = new Point(22, 118),
                Width = 390
            };

            btnBrowse = new Button
            {
                Text = "Chọn...",
                Location = new Point(420, 116),
                Size = new Size(82, 27),
                BackColor = Color.FromArgb(241, 245, 249),
                FlatStyle = FlatStyle.Flat
            };
            btnBrowse.Click += OnBrowse;

            chkDesktop = new CheckBox
            {
                Text = "Tạo biểu tượng ngoài màn hình nền (Desktop)",
                Checked = true,
                AutoSize = true,
                Location = new Point(22, 160)
            };

            chkStartMenu = new CheckBox
            {
                Text = "Tạo lối tắt trong Start Menu",
                Checked = true,
                AutoSize = true,
                Location = new Point(22, 188)
            };

            chkLaunch = new CheckBox
            {
                Text = "Khởi chạy ứng dụng Happy Tails ngay sau khi cài đặt hoàn tất",
                Checked = true,
                AutoSize = true,
                Location = new Point(22, 216)
            };

            lblStatus = new Label
            {
                Text = "Sẵn sàng cài đặt.",
                Location = new Point(22, 248),
                AutoSize = true,
                ForeColor = Color.FromArgb(71, 85, 105)
            };

            progressBar = new ProgressBar
            {
                Location = new Point(22, 270),
                Size = new Size(480, 14),
                Style = ProgressBarStyle.Continuous
            };

            btnInstall = new Button
            {
                Text = "Cài đặt ngay",
                Location = new Point(282, 294),
                Size = new Size(120, 32),
                BackColor = Color.FromArgb(2, 132, 199),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold)
            };
            btnInstall.FlatAppearance.BorderSize = 0;
            btnInstall.Click += OnInstall;

            btnCancel = new Button
            {
                Text = "Đóng",
                Location = new Point(412, 294),
                Size = new Size(90, 32),
                FlatStyle = FlatStyle.Flat
            };
            btnCancel.Click += (s, e) => Close();

            Controls.AddRange(new Control[] {
                header, lblDir, txtDir, btnBrowse,
                chkDesktop, chkStartMenu, chkLaunch,
                lblStatus, progressBar, btnInstall, btnCancel
            });
        }

        private void OnBrowse(object sender, EventArgs e)
        {
            using (var dlg = new FolderBrowserDialog())
            {
                dlg.Description = "Chọn thư mục cài đặt Happy Tails PetShop";
                dlg.SelectedPath = txtDir.Text;
                if (dlg.ShowDialog(this) == DialogResult.OK)
                {
                    txtDir.Text = Path.Combine(dlg.SelectedPath, "HappyTails");
                }
            }
        }

        private async void OnInstall(object sender, EventArgs e)
        {
            string targetDir = txtDir.Text.Trim();
            if (string.IsNullOrEmpty(targetDir))
            {
                MessageBox.Show(this, "Vui lòng chọn thư mục cài đặt!", "Thông báo", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            btnInstall.Enabled = false;
            btnBrowse.Enabled = false;
            txtDir.ReadOnly = true;
            progressBar.Style = ProgressBarStyle.Marquee;
            lblStatus.Text = "Đang giải nén nền tảng JRE 17 và thư viện ứng dụng...";

            bool createDesk = chkDesktop.Checked;
            bool createStart = chkStartMenu.Checked;
            bool launchNow = chkLaunch.Checked;

            try
            {
                await Task.Run(() => ExtractPayload(targetDir, createDesk, createStart));

                progressBar.Style = ProgressBarStyle.Continuous;
                progressBar.Value = 100;
                lblStatus.Text = "Đã cài đặt hoàn tất tại: " + targetDir;

                string exePath = Path.Combine(targetDir, "HappyTails.exe");
                MessageBox.Show(this,
                    "Cài đặt Happy Tails PetShop thành công!\n\nThư mục cài đặt:\n" + targetDir +
                    "\n\nLưu ý: Nếu đổi cấu hình SQL Server, bạn có thể sửa tệp:\n" + Path.Combine(targetDir, "config", "db.properties"),
                    "Hoàn tất cài đặt", MessageBoxButtons.OK, MessageBoxIcon.Information);

                if (launchNow && File.Exists(exePath))
                {
                    Process.Start(new ProcessStartInfo
                    {
                        FileName = exePath,
                        WorkingDirectory = targetDir,
                        UseShellExecute = true
                    });
                }
                Close();
            }
            catch (Exception ex)
            {
                progressBar.Style = ProgressBarStyle.Continuous;
                progressBar.Value = 0;
                btnInstall.Enabled = true;
                btnBrowse.Enabled = true;
                txtDir.ReadOnly = false;
                lblStatus.Text = "Cài đặt thất bại.";
                MessageBox.Show(this, "Lỗi khi cài đặt: " + ex.Message, "Lỗi", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private static void ExtractPayload(string targetDir, bool createDesk, bool createStart)
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            using (Stream resStream = asm.GetManifestResourceStream("payload.zip"))
            {
                if (resStream == null)
                    throw new InvalidOperationException("Không tìm thấy gói dữ liệu cài đặt đính kèm!");

                string backupDbProp = null;
                string dbPropPath = Path.Combine(targetDir, "config", "db.properties");
                if (Directory.Exists(targetDir))
                {
                    // Giữ lại file config/db.properties nếu người dùng đã tùy chỉnh trước đó
                    if (File.Exists(dbPropPath))
                    {
                        backupDbProp = File.ReadAllText(dbPropPath);
                    }
                    Directory.Delete(targetDir, true);
                }
                Directory.CreateDirectory(targetDir);

                using (ZipArchive archive = new ZipArchive(resStream, ZipArchiveMode.Read))
                {
                    foreach (ZipArchiveEntry entry in archive.Entries)
                    {
                        string relPath = entry.FullName.Replace('\\', '/');
                        if (relPath.StartsWith("HappyTails/"))
                        {
                            relPath = relPath.Substring("HappyTails/".Length);
                        }
                        if (string.IsNullOrEmpty(relPath)) continue;

                        string destPath = Path.Combine(targetDir, relPath.Replace('/', Path.DirectorySeparatorChar));
                        if (entry.FullName.EndsWith("/") || entry.FullName.EndsWith("\\"))
                        {
                            Directory.CreateDirectory(destPath);
                            continue;
                        }

                        string parent = Path.GetDirectoryName(destPath);
                        if (!string.IsNullOrEmpty(parent))
                        {
                            Directory.CreateDirectory(parent);
                        }
                        entry.ExtractToFile(destPath, true);
                    }
                }

                if (backupDbProp != null)
                {
                    Directory.CreateDirectory(Path.Combine(targetDir, "config"));
                    File.WriteAllText(dbPropPath, backupDbProp);
                }
            }

            string exePath = Path.Combine(targetDir, "HappyTails.exe");
            if (createDesk)
            {
                string deskLink = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "Happy Tails PetShop.lnk");
                CreateShortcut(deskLink, exePath, targetDir);
            }
            if (createStart)
            {
                string startLink = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), "Happy Tails PetShop.lnk");
                CreateShortcut(startLink, exePath, targetDir);
            }
        }

        private static void CreateShortcut(string shortcutPath, string targetExe, string workingDir)
        {
            Type shellType = Type.GetTypeFromProgID("WScript.Shell");
            if (shellType == null) return;
            dynamic shell = Activator.CreateInstance(shellType);
            dynamic shortcut = shell.CreateShortcut(shortcutPath);
            shortcut.TargetPath = targetExe;
            shortcut.WorkingDirectory = workingDir;
            shortcut.IconLocation = targetExe + ",0";
            shortcut.Description = "Hệ thống quản lý cửa hàng thú cưng Happy Tails";
            shortcut.Save();
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new SetupForm());
        }
    }
}
