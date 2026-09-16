#!/usr/bin/env python3
import os
import sys
import subprocess
import json
import pathlib
import tty
import termios
import select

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
    """Xóa sạch màn hình console và bộ nhớ cuộn (scrollback)."""
    os.system('clear')
    sys.stdout.write('\033[H\033[2J\033[3J')
    sys.stdout.flush()

def setup():
    """Chạy các lệnh setup hệ thống ban đầu ngay khi chạy script."""
    clear_console()
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}              BẮT ĐẦU SETUP HỆ THỐNG BAN ĐẦU (KDE FEDORA)              {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    
    # 1. Update DNF package repositories
    print(f"\n{Colors.OKBLUE}[1/3] Cập nhật danh sách gói DNF...{Colors.ENDC}")
    subprocess.run("sudo dnf check-update || true", shell=True, executable='/bin/bash')

    # 2. Setup Flathub repository
    print(f"\n{Colors.OKBLUE}[2/3] Thêm kho Flathub cho Flatpak...{Colors.ENDC}")
    subprocess.run("flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo", shell=True, executable='/bin/bash')

    # 3. Ensure essential packages are installed
    print(f"\n{Colors.OKBLUE}[3/3] Cài đặt gói công cụ hệ thống cơ bản (git, curl, wget, dnf-plugins-core)...{Colors.ENDC}")
    subprocess.run("sudo dnf install -y git curl wget dnf-plugins-core", shell=True, executable='/bin/bash')

    print(f"\n{Colors.OKGREEN}[✓] Hoàn thành setup hệ thống ban đầu!{Colors.ENDC}\n")
    print(f"{Colors.DIM}Nhấn Enter để tiếp tục đến Menu chọn ứng dụng...{Colors.ENDC}")
    input()

def load_all_configs():
    """Đọc toàn bộ file json trong thư mục resource."""
    base_dir = pathlib.Path(__file__).parent / "resource"
    items = []
    
    if not base_dir.exists():
        print(f"{Colors.FAIL}Lỗi: Không tìm thấy thư mục resource tại {base_dir}{Colors.ENDC}")
        return items

    json_files = sorted(list(base_dir.glob("*.json")))
    for json_file in json_files:
        cat_name = json_file.stem.replace('-', ' ').replace('_', ' ').title()
        try:
            with open(json_file, 'r', encoding='utf-8') as f:
                data = json.load(f)
                if isinstance(data, list):
                    for entry in data:
                        entry['category'] = cat_name
                        entry['checked'] = False
                        entry['source_file'] = json_file.name
                        items.append(entry)
        except Exception as e:
            print(f"{Colors.FAIL}Lỗi đọc file {json_file.name}: {e}{Colors.ENDC}")
            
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



def render_tui(items, current_idx):
    """Hiển thị giao diện menu TUI."""
    clear_console()
    print(f"{Colors.HEADER}{Colors.BOLD}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}{Colors.BOLD}            FEDORA KDE - DANH SÁCH ỨNG DỤNG & CÔNG CỤ CÀI ĐẶT           {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f" {Colors.OKBLUE}[w/s hoặc Up/Down]{Colors.ENDC}: Di chuyển  |  {Colors.OKBLUE}[Space]{Colors.ENDC}: Chọn/Bỏ chọn")
    print(f" {Colors.OKBLUE}[a]{Colors.ENDC}: Chọn tất cả/Bỏ chọn   |  {Colors.OKBLUE}[c]{Colors.ENDC}: Clear console")
    print(f" {Colors.OKGREEN}[Enter]{Colors.ENDC}: Cài đặt              |  {Colors.FAIL}[q]{Colors.ENDC}: Thoát")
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
            # Highlight item đang chọn
            line = f" > {checkbox} {Colors.REVERSE}{Colors.BOLD}{item['name']}{Colors.ENDC} {Colors.DIM}{source_tag}{Colors.ENDC}"
        else:
            line = f"   {checkbox} {item['name']} {Colors.DIM}{source_tag}{Colors.ENDC}"
            
        print(line)

    print(f"\n{Colors.DIM}------------------------------------------------------------------------{Colors.ENDC}")
    print(f" Tổng cộng: {len(items)} mục  |  {Colors.OKGREEN}Đã chọn: {selected_count} mục{Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")

def run_menu(items):
    """Chạy vòng lặp điều khiển menu TUI."""
    if not items:
        print(f"{Colors.FAIL}Không có ứng dụng nào được tải từ các file JSON.{Colors.ENDC}")
        return []

    current_idx = 0
    while True:
        render_tui(items, current_idx)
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
            selected = [item for item in items if item['checked']]
            return selected
        elif key in ('QUIT', 'ESC'):
            print(f"\n{Colors.WARNING}Đã hủy cài đặt. Thoát chương trình.{Colors.ENDC}")
            sys.exit(0)

def install_applications(selected_items):
    """Tiến hành cài đặt các ứng dụng đã được chọn."""
    if not selected_items:
        print(f"{Colors.WARNING}Không có ứng dụng nào được chọn để cài đặt.{Colors.ENDC}")
        return

    clear_console()
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}                 BẮT ĐẦU CÀI ĐẶT {len(selected_items)} ỨNG DỤNG/CÔNG CỤ              {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}\n")

    success_list = []
    failed_list = []

    for idx, item in enumerate(selected_items, 1):
        name = item.get('name', 'Unknown')
        cmds = item.get('command', [])
        
        print(f"{Colors.OKBLUE}[{idx}/{len(selected_items)}] Đang cài đặt: {Colors.BOLD}{name}{Colors.ENDC}...")

        try:
            commands = cmds if isinstance(cmds, list) else [str(cmds)]
            failed_command = None

            for command in commands:
                print(f"{Colors.DIM}$ {command}{Colors.ENDC}")
                result = subprocess.run(command, shell=True, executable='/bin/bash')
                if result.returncode != 0:
                    failed_command = command
                    break

            if failed_command is None:
                print(f"{Colors.OKGREEN}[✓] Cài đặt thành công {name}!{Colors.ENDC}\n")
                success_list.append(name)
            else:
                print(f"\n{Colors.FAIL}{Colors.BOLD}========================================================================{Colors.ENDC}")
                print(f"{Colors.FAIL}{Colors.BOLD}[✗] LỖI CÀI ĐẶT: {name}{Colors.ENDC}")
                print(f"{Colors.FAIL}Mã lỗi returncode: {result.returncode}{Colors.ENDC}")
                print(f"{Colors.FAIL}Lệnh thất bại: {failed_command}{Colors.ENDC}")
                print(f"{Colors.FAIL}{Colors.BOLD}========================================================================{Colors.ENDC}\n")
                failed_list.append((name, failed_command))
                
                # Hỏi ý kiến người dùng khi gặp lỗi
                print(f"{Colors.WARNING}Nhấn [c] để tiếp tục cài các app khác, hoặc phím bất kỳ khác để dừng...{Colors.ENDC}")
                choice = input().strip().lower()
                if choice != 'c':
                    print(f"{Colors.FAIL}Đã dừng quá trình cài đặt theo yêu cầu.{Colors.ENDC}")
                    break
        except Exception as e:
            print(f"\n{Colors.FAIL}[✗] Ngoại lệ xảy ra khi cài đặt {name}: {e}{Colors.ENDC}\n")
            failed_list.append((name, str(e)))
            print(f"{Colors.WARNING}Nhấn [c] để tiếp tục cài các app khác, hoặc phím bất kỳ khác để dừng...{Colors.ENDC}")
            choice = input().strip().lower()
            if choice != 'c':
                break

    # Tổng kết
    print(f"\n{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f"{Colors.OKCYAN}{Colors.BOLD}                        KẾT QUẢ CÀI ĐẶT                                 {Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}")
    print(f" Thành công: {Colors.OKGREEN}{len(success_list)}/{len(selected_items)}{Colors.ENDC}")
    for s_name in success_list:
        print(f"  - {Colors.OKGREEN}{s_name}{Colors.ENDC}")

    if failed_list:
        print(f"\n Thất bại: {Colors.FAIL}{len(failed_list)}/{len(selected_items)}{Colors.ENDC}")
        for f_name, err in failed_list:
            print(f"  - {Colors.FAIL}{f_name}{Colors.ENDC}")
    print(f"{Colors.HEADER}========================================================================{Colors.ENDC}\n")

def main():
    # 1. Chạy setup ban đầu
    setup()

    # 2. Đọc file config json
    items = load_all_configs()

    # 3. Hiển thị menu TUI cho người dùng tick chọn
    selected_items = run_menu(items)

    # 4. Thực thi cài đặt các app đã chọn
    install_applications(selected_items)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print(f"\n{Colors.WARNING}\nChương trình bị ngắt bởi người dùng (Ctrl+C).{Colors.ENDC}")
        sys.exit(0)