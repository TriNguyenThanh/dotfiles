#!/usr/bin/env python3
import os
import sys
import subprocess
import json
import pathlib
import tty
import termios
import select
import re
import shlex

class Colors:
    HEADER = '\033[95m'
    OKBLUE = '\033[94m'
    OKCYAN = '\033[96m'
    OKGREEN = '\033[92m'
    WARNING = '\033[93m'
    FAIL = '\033[91m'
    ENDC = '\033[0m'
    BOLD = '\033[1m'
    DIM = '\033[2m'
    REVERSE = '\033[7m'

def clear_console():
    os.system('clear')
    sys.stdout.write('\033[H\033[2J\033[3J')
    sys.stdout.flush()

def setup():
    """Chạy các lệnh setup hệ thống ban đầu ngay khi chạy script."""
    clear_console()
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}              BẮT ĐẦU SETUP HỆ THỐNG BAN ĐẦU (KDE FEDORA)              {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    
    # 1. Update DNF package metadata
    print(f"\n{Colors.OKBLUE}[1/3] Cập nhật danh sách gói DNF...{Colors.ENDC}")
    subprocess.run("sudo dnf makecache", shell=True, executable='/bin/bash')

    # 2. Setup Flathub repository
    print(f"\n{Colors.OKBLUE}[2/3] Thêm kho Flathub cho Flatpak...{Colors.ENDC}")
    subprocess.run("sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo", shell=True, executable='/bin/bash')

    # 3. Ensure essential packages are installed
    print(f"\n{Colors.OKBLUE}[3/3] Cài đặt gói công cụ hệ thống cơ bản (git, curl, wget, dnf-plugins-core)...{Colors.ENDC}")
    subprocess.run("sudo dnf install -y git curl wget dnf-plugins-core", shell=True, executable='/bin/bash')

    print(f"\n{Colors.OKGREEN}[✓] Hoàn thành setup hệ thống ban đầu!{Colors.ENDC}\n")
    print(f"{Colors.DIM}Nhấn Enter để tiếp tục đến Menu tùy chọn...{Colors.ENDC}")
    input()

def load_configs_by_file():
    """Đọc các file json trong thư mục resource, tách riêng theo từng file."""
    base_dir = pathlib.Path(__file__).parent / "resource"
    groups = []

    if not base_dir.exists():
        print(f"{Colors.FAIL}Lỗi: Không tìm thấy thư mục resource tại {base_dir}{Colors.ENDC}")
        return groups

    json_files = sorted(list(base_dir.glob("*.json")))
    for json_file in json_files:
        cat_name = json_file.stem.replace('-', ' ').replace('_', ' ').title()
        try:
            with open(json_file, 'r', encoding='utf-8') as f:
                data = json.load(f)
                if isinstance(data, list):
                    entries = []
                    for entry in data:
                        entry['category'] = cat_name
                        entry['checked'] = False
                        entry['source_file'] = json_file.name
                        entries.append(entry)
                    groups.append({
                        'name': cat_name,
                        'file': json_file.name,
                        'items': entries,
                    })
        except Exception as e:
            print(f"{Colors.FAIL}Lỗi đọc file {json_file.name}: {e}{Colors.ENDC}")

    return groups

def load_all_configs():
    """Đọc toàn bộ file json trong thư mục resource thành 1 danh sách phẳng."""
    items = []
    for group in load_configs_by_file():
        items.extend(group['items'])
    return items

def get_key():
    """Đọc 1 phím từ bàn phím ở raw mode bằng os.read để nhận diện chính xác phím mũi tên."""
    fd = sys.stdin.fileno()
    old_settings = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        ch = os.read(fd, 1).decode('utf-8', errors='ignore')
        if ch == '\x1b':
            rlist, _, _ = select.select([fd], [], [], 0.05)
            if rlist:
                seq = os.read(fd, 10).decode('utf-8', errors='ignore')
                if 'A' in seq:
                    return 'UP'
                elif 'B' in seq:
                    return 'DOWN'
            return 'ESC'
        elif ch.lower() in ('w', 'k'):
            return 'UP'
        elif ch.lower() in ('s', 'j'):
            return 'DOWN'
        elif ch == ' ':
            return 'SPACE'
        elif ch in ('\r', '\n'):
            return 'ENTER'
        elif ch.lower() == 'a':
            return 'ALL'
        elif ch.lower() == 'c':
            return 'CLEAR'
        elif ch.lower() == 'q':
            return 'QUIT'
        return ch
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old_settings)



def render_tui(items, current_idx, title=None):
    """Hiển thị giao diện menu TUI với từng app là một tùy chọn riêng biệt."""
    clear_console()
    heading = title or "DANH SÁCH ỨNG DỤNG & CÔNG CỤ CÀI ĐẶT"
    print(f"{Colors.HEADER}{Colors.BOLD}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}{Colors.BOLD}   FEDORA KDE - {heading}{Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f" {Colors.OKBLUE}[w/s hoặc Up/Down]{Colors.ENDC}: Di chuyển  |  {Colors.OKBLUE}[Space]{Colors.ENDC}: Chọn/Bỏ chọn")
    print(f" {Colors.OKBLUE}[a]{Colors.ENDC}: Chọn tất cả/Bỏ chọn   |  {Colors.OKBLUE}[c]{Colors.ENDC}: Clear console")
    print(f" {Colors.OKGREEN}[Enter]{Colors.ENDC}: Gộp & Cài đặt      |  {Colors.FAIL}[q / ESC]{Colors.ENDC}: Quay lại")
    print(f"{Colors.DIM}------------------------------------------------------------------------{Colors.ENDC}")

    current_cat = None
    selected_count = sum(1 for item in items if item['checked'])

    for idx, item in enumerate(items):
        if item['category'] != current_cat:
            current_cat = item['category']
            print(f"\n {Colors.WARNING}{Colors.BOLD}--- {current_cat} ---{Colors.ENDC}")

        checkbox = f"{Colors.OKGREEN}[X]{Colors.ENDC}" if item['checked'] else "[ ]"
        source_tag = f"({item.get('source') or item.get('type') or 'app'})"

        if idx == current_idx:
            line = f" > {checkbox} {Colors.REVERSE}{Colors.BOLD}{item['name']}{Colors.ENDC} {Colors.DIM}{source_tag}{Colors.ENDC}"
        else:
            line = f"   {checkbox} {item['name']} {Colors.DIM}{source_tag}{Colors.ENDC}"

        print(line)

    print(f"\n{Colors.DIM}------------------------------------------------------------------------{Colors.ENDC}")
    print(f" Tổng cộng: {len(items)} mục  |  {Colors.OKGREEN}Đã chọn: {selected_count} mục{Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")

def run_menu(items, title=None, return_on_back=True):
    """Chạy vòng lặp điều khiển menu TUI cho danh sách app."""
    if not items:
        print(f"{Colors.FAIL}Không có ứng dụng nào được tải từ các file JSON.{Colors.ENDC}")
        return None

    current_idx = 0
    while True:
        render_tui(items, current_idx, title=title)
        key = get_key()

        if key == 'UP':
            current_idx = (current_idx - 1) % len(items)
        elif key == 'DOWN':
            current_idx = (current_idx + 1) % len(items)
        elif key == 'SPACE':
            items[current_idx]['checked'] = not items[current_idx]['checked']
        elif key == 'ALL':
            all_checked = all(item['checked'] for item in items)
            for item in items:
                item['checked'] = not all_checked
        elif key == 'CLEAR':
            clear_console()
        elif key == 'ENTER':
            return [item for item in items if item['checked']]
        elif key in ('QUIT', 'ESC'):
            if not return_on_back:
                print(f"\n{Colors.WARNING}Đã hủy cài đặt. Thoát chương trình.{Colors.ENDC}")
                sys.exit(0)
            return None

_DNF_INSTALL_RE = re.compile(
    r'^sudo\s+dnf\s+(?:(?:-y|--assumeyes)\s+)?install\s+(?:(?:-y|--assumeyes)\s+)?(.+)$'
)
_FLATPAK_INSTALL_RE = re.compile(
    r'^flatpak\s+install\s+(?:(?:-y|--assumeyes)\s+)?flathub\s+(?:(?:-y|--assumeyes)\s+)?(.+)$'
)

def _wrap_step(cmd):
    """Bọc các lệnh nhiều dòng hoặc có dấu ';' để nối bằng '&&' an toàn."""
    stripped = cmd.strip()
    if '\n' in stripped:
        return f"{{\n{stripped}\n}}"
    if ';' in stripped or stripped.startswith(('if ', 'for ', 'while ')):
        return f"{{ {stripped.rstrip(';')}; }}"
    return stripped

def build_combined_command(selected_items):
    """Gộp các app/lệnh đã chọn thành một câu lệnh bash duy nhất."""
    pre_steps = []
    dnf_packages = []
    flatpak_apps = []
    post_steps = []

    for item in selected_items:
        cmds = item.get('command', [])
        commands = cmds if isinstance(cmds, list) else [str(cmds)]

        if item.get('type') == 'system-command' or item.get('source_file') == 'system-command.json':
            post_steps.extend(commands)
            continue

        # Tìm lệnh dnf install chính (chỉ gộp gói repo; bỏ qua URL .rpm ngoài để tránh 1 link lỗi làm hỏng cả batch)
        dnf_indices = [
            i for i, c in enumerate(commands)
            if _DNF_INSTALL_RE.match(c.strip()) and '://' not in c
        ]
        main_dnf_idx = dnf_indices[-1] if dnf_indices else None

        for idx, cmd in enumerate(commands):
            stripped = cmd.strip()
            if idx == main_dnf_idx:
                match = _DNF_INSTALL_RE.match(stripped)
                for tok in shlex.split(match.group(1)):
                    if tok not in ('-y', '--assumeyes') and tok not in dnf_packages:
                        dnf_packages.append(tok)
                continue

            fp_match = _FLATPAK_INSTALL_RE.match(stripped)
            if fp_match:
                for tok in shlex.split(fp_match.group(1)):
                    if tok not in ('-y', '--assumeyes') and tok not in flatpak_apps:
                        flatpak_apps.append(tok)
                continue

            if main_dnf_idx is not None and idx < main_dnf_idx:
                pre_steps.append(stripped)
            else:
                post_steps.append(stripped)

    ordered_steps = []
    ordered_steps.extend(_wrap_step(step) for step in pre_steps)
    if dnf_packages:
        ordered_steps.append("sudo dnf install -y " + " ".join(shlex.quote(pkg) for pkg in dnf_packages))
    if flatpak_apps:
        ordered_steps.append("sudo flatpak install -y --system flathub " + " ".join(shlex.quote(app) for app in flatpak_apps))
    ordered_steps.extend(_wrap_step(step) for step in post_steps)

    return " && ".join(ordered_steps)

def install_applications(selected_items):
    """Gộp các ứng dụng đã chọn và chạy bằng một câu lệnh duy nhất."""
    if not selected_items:
        print(f"{Colors.WARNING}Không có ứng dụng nào được chọn để cài đặt.{Colors.ENDC}")
        return

    combined_command = build_combined_command(selected_items)
    if not combined_command:
        print(f"{Colors.WARNING}Không tìm thấy lệnh thực thi nào cho các mục đã chọn.{Colors.ENDC}")
        return

    clear_console()
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}{Colors.BOLD}           BẮT ĐẦU THỰC THI GỘP {len(selected_items)} MỤC ĐÃ CHỌN           {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}\n")

    print(f"{Colors.OKBLUE}Danh sách đã chọn:{Colors.ENDC}")
    for item in selected_items:
        print(f"  - {item.get('name', 'Unknown')} {Colors.DIM}({item.get('category', '')}){Colors.ENDC}")

    print(f"\n{Colors.OKBLUE}Câu lệnh gộp sẽ chạy:{Colors.ENDC}")
    print(f"{Colors.DIM}$ {combined_command}{Colors.ENDC}\n")

    result = subprocess.run(combined_command, shell=True, executable='/bin/bash')

    print(f"\n{Colors.HEADER}========================================================================{Colors.ENDC}")
    if result.returncode == 0:
        print(f"{Colors.OKGREEN}{Colors.BOLD}[✓] Đã cài đặt/thực thi thành công toàn bộ {len(selected_items)} mục!{Colors.ENDC}")
    else:
        print(f"{Colors.FAIL}{Colors.BOLD}[✗] Quá trình thực thi dừng với mã lỗi: {result.returncode}{Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}\n")
    print(f"{Colors.DIM}Nhấn Enter để quay lại Menu chính...{Colors.ENDC}")
    input()

def debloat():
    """Gỡ bỏ các gói phần mềm mặc định không cần thiết trên Fedora KDE."""
    commands = [
        "sudo dnf remove akregator dragon elisa-player kaddressbook kamoso kcharselect kfind kget kmag kmahjongg kmail kmines kmouth kolourpaint kontact konversation korganizer kpat krdc krfb neochat skanpage",
        "sudo dnf remove 'libreoffice*' firefox",
        "sudo dnf remove ibus",
    ]

    clear_console()
    print(f"{Colors.HEADER}{Colors.BOLD}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}{Colors.BOLD}                      DEBLOAT HỆ THỐNG (KDE FEDORA)                   {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}\n")

    for idx, command in enumerate(commands, 1):
        print(f"{Colors.OKBLUE}[{idx}/{len(commands)}] Đang chạy lệnh gỡ phần mềm...{Colors.ENDC}")
        print(f"{Colors.DIM}$ {command}{Colors.ENDC}")
        result = subprocess.run(command, shell=True, executable='/bin/bash')
        if result.returncode == 0:
            print(f"{Colors.OKGREEN}[✓] Hoàn tất bước {idx}/{len(commands)}.{Colors.ENDC}\n")
        else:
            print(f"{Colors.WARNING}[!] Bước {idx}/{len(commands)} kết thúc với mã {result.returncode} (có thể gói không tồn tại hoặc đã hủy).{Colors.ENDC}\n")

    print(f"{Colors.OKGREEN}[✓] Đã hoàn thành quá trình Debloat!{Colors.ENDC}")
    print(f"{Colors.DIM}Nhấn Enter để quay lại Menu tùy chọn...{Colors.ENDC}")
    input()

def run_mode_menu():
    """Hiển thị menu lựa chọn giữa Debloat và Install sau khi setup ban đầu."""
    options = [
        ("Debloat", "Gỡ các phần mềm mặc định (KDE bloatware, LibreOffice, Firefox, IBus)"),
        ("Install", "Chọn từng ứng dụng/công cụ và gộp thành 1 câu lệnh cài đặt"),
    ]
    current_idx = 0

    while True:
        clear_console()
        print(f"{Colors.HEADER}{Colors.BOLD}========================================================================{Colors.ENDC}")
        print(f"{Colors.OKCYAN}{Colors.BOLD}                   FEDORA KDE - CHỌN CHẾ ĐỘ THỰC HIỆN                   {Colors.ENDC}")
        print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
        print(f" {Colors.OKBLUE}[w/s hoặc Up/Down]{Colors.ENDC}: Di chuyển  |  {Colors.OKGREEN}[Enter]{Colors.ENDC}: Chọn  |  {Colors.FAIL}[q]{Colors.ENDC}: Thoát")
        print(f"{Colors.DIM}------------------------------------------------------------------------{Colors.ENDC}\n")

        for idx, (label, desc) in enumerate(options):
            if idx == current_idx:
                print(f" > {Colors.REVERSE}{Colors.BOLD} {label} {Colors.ENDC} {Colors.DIM}- {desc}{Colors.ENDC}")
            else:
                print(f"   {label} {Colors.DIM}- {desc}{Colors.ENDC}")

        print(f"\n{Colors.HEADER}========================================================================{Colors.ENDC}")
        key = get_key()

        if key == 'UP':
            current_idx = (current_idx - 1) % len(options)
        elif key == 'DOWN':
            current_idx = (current_idx + 1) % len(options)
        elif key == 'CLEAR':
            clear_console()
        elif key == 'ENTER':
            return options[current_idx][0]
        elif key in ('QUIT', 'ESC'):
            print(f"\n{Colors.WARNING}Thoát chương trình.{Colors.ENDC}")
            sys.exit(0)

def main():
    os.environ.setdefault("DOTFILES_DIR", str(pathlib.Path(__file__).resolve().parent.parent))

    # 1. Chạy setup ban đầu
    setup()

    # 2. Đọc toàn bộ ứng dụng (mỗi app là 1 tùy chọn riêng biệt)
    items = load_all_configs()

    # 3. Menu chọn chế độ Debloat hoặc Install
    while True:
        mode = run_mode_menu()
        if mode == "Debloat":
            debloat()
        elif mode == "Install":
            selected_items = run_menu(items, return_on_back=True)
            if selected_items is None:
                continue
            if not selected_items:
                print(f"\n{Colors.WARNING}Không có ứng dụng nào được chọn để cài đặt.{Colors.ENDC}")
                print(f"{Colors.DIM}Nhấn Enter để quay lại Menu tùy chọn...{Colors.ENDC}")
                input()
            else:
                install_applications(selected_items)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print(f"\n{Colors.WARNING}\nChương trình bị ngắt bởi người dùng (Ctrl+C).{Colors.ENDC}")
        sys.exit(0)