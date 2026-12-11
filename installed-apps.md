# Danh sách ứng dụng & công cụ cần nhớ khi cài lại OS

Tài liệu này lưu lại các ứng dụng, công cụ và kho phần mềm quan trọng (đã lọc bỏ rác Hyprland/illogical-impulse và các gói nền mặc định của Fedora KDE).

---

## 1. DNF — Kho ngoài, COPR & RPM cài tay

### Kho bên thứ 3 & COPR nên bật lại
- `google-chrome` -> `google-chrome-stable`
- `code` (Visual Studio Code) -> `code`
- `docker-ce-stable` -> `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`, `docker-ce-rootless-extras`, `docker-model-plugin`
- `gh-cli` -> `gh`
- `cloudflare-warp-stable` -> `cloudflare-warp`
- `tailscale-stable` -> `tailscale`
- `teamviewer` -> `teamviewer`
- `k6` -> `k6`
- COPR `zeno/scrcpy` -> `scrcpy`
- COPR `atim/starship` -> `starship`
- COPR `deltacopy/darkly` -> `darkly`, `darkly-qt5`, `darkly-qt6`
- RPM cài trực tiếp (`@commandline`): `cc-switch`

### Driver NVIDIA & Codec (RPM Fusion + Cisco OpenH264)
- `akmod-nvidia`, `xorg-x11-drv-nvidia`, `xorg-x11-drv-nvidia-cuda`, `nvidia-settings`, `nvidia-persistenced`, `nvidia-modprobe`
- `v4l2loopback`, `akmod-v4l2loopback`
- `vlc-plugins-freeworld`, `x264-libs`, `x265-libs`, `openh264`

---

## 2. DNF — Kho Fedora chính (`fedora` / `updates`)

### Ngôn ngữ lập trình & Build tools
```bash
sudo dnf install -y \
  git gcc-c++ clang cmake \
  python3.12 python3.12-devel python3-devel python3-pip pipx uv \
  nodejs22 nodejs22-npm nodejs-corepack \
  golang java-25-openjdk java-25-openjdk-devel \
  qt6-qtbase-devel qt6-qttools-devel gtk4-devel libadwaita-devel \
  libsoup3-devel libunwind-devel libdbusmenu-gtk3-devel gobject-introspection-devel
```

### Shell & CLI tiện ích
```bash
sudo dnf install -y \
  zsh fish \
  btop eza fastfetch glances ncdu rsync tealdeer tree yq dos2unix \
  7zip unzip zip cabextract \
  nmap nmap-ncat tcpdump traceroute whois minicom bind-utils \
  openssh-server openssh-clients gnupg2 toolbox
```

### App Desktop, Tiếng Việt & Fonts
```bash
sudo dnf install -y \
  fcitx5-unikey easyeffects kvantum pavucontrol qalculate \
  libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-draw libreoffice-math \
  tesseract tesseract-langpack-chi_sim translate-shell \
  jetbrains-mono-fonts-all twitter-twemoji-fonts aajohan-comfortaa-fonts
```

### Snapshot & Rollback (Btrfs)
```bash
sudo dnf install -y snapper btrfs-assistant
# Tùy chọn thêm nếu muốn tích hợp hook chụp snapshot tự động cho dnf5:
# sudo dnf install -y libdnf5-plugin-actions
```

---

## 3. Node.js Global (`npm`)

```bash
npm install -g gitnexus newman pnpm
```

---

## 4. Flatpak

```bash
flatpak install -y flathub \
  com.discordapp.Discord \
  com.github.tchx84.Flatseal \
  com.obsproject.Studio \
  it.mijorus.gearlever \
  org.dbgate.DbGate \
  org.gimp.GIMP \
  org.gnome.Loupe \
  org.localsend.localsend_app \
  org.videolan.VLC
```
*(Tùy chọn game nếu chơi lại: `org.freesmlauncher.FreesmLauncher`, `org.vinegarhq.Sober`)*

---

## 5. AppImage & Tool rời trong `~/Applications`
- `bruno.appimage`
- `reqable.appimage`
- `zalo.appimage`
- `JMeter` (`apache-jmeter-5.6.3`)
- `CLI-proxy`
- `hyperos-debloater`

---

## 6. Cách tự cập nhật lại danh sách thô từ terminal (nếu cài thêm app mới)

```bash
# Lưu danh sách DNF userinstalled
dnf repoquery --userinstalled --qf "%{name}\t%{from_repo}\n" | sort -u > ~/Code/dotfiles/dnf-packages.txt

# Lưu danh sách Flatpak & npm global
flatpak list --app --columns=name,application,version > ~/Code/dotfiles/flatpak-packages.txt
npm list -g --depth=0 > ~/Code/dotfiles/npm-global.txt
```
