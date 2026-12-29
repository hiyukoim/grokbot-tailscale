<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · Tiếng Việt · <a href="README.tr.md">Türkçe</a></p>

Đây là cấu hình tối giản giúp **Tailscale không bị mất sau mỗi lần cập nhật hệ điều hành** trên máy tính Linux dùng chung của Grok Bot. Cấu hình này không dùng gói apt của root hay systemd. Các tệp nhị phân tĩnh chính thức và trạng thái (state) của node Tailscale được lưu trong `$HOME` (`/home/box`), là vùng được giữ lại. Nhờ vậy, dù ổ đĩa hệ điều hành bị thay thế, bạn vẫn có thể quay lại đúng node cũ chỉ với **một lệnh và không cần xác thực lại**.

Cách làm được lấy cảm hứng từ [dots-tailscale](https://github.com/abruption/dots-tailscale), nhưng dự án này không có máy chủ SSH hay shim giao tiếp mà chỉ tập trung vào việc giữ cho Tailscale luôn tồn tại. Đây là dự án cá nhân, không phải công cụ chính thức của Tailscale.

**Phiên bản sử dụng:** Tailscale `1.106.6` (có thể đổi bằng `TAILSCALE_VERSION`). `install.sh` kiểm tra tệp nén bằng `.sha256` được công bố trên `pkgs.tailscale.com`. Nếu không tải được `.sha256`, script sẽ hiện cảnh báo và tiếp tục mà không kiểm tra. Ngoài ra, chỉ riêng việc checksum khớp không chứng minh được ai đã phát hành tệp.

**Đã thử nghiệm trên:** gói Grok Bot giá 30 đô la Mỹ mỗi tháng, do tác giả dự án thực hiện.

## Vì sao Tailscale bị mất

| Khu vực | Khi cập nhật hệ điều hành | Nội dung ví dụ |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Bị thay thế hoàn toàn bằng image nền mới** | `tailscale` cài bằng apt, `/var/lib/tailscale`, thiết lập hold của apt, các unit systemd |
| `/home/box`, `/workspace` | **Được giữ nguyên** | Các tệp nhị phân và state do repo này cài đặt |

Dùng hold của apt hay kho apt chính thức đều không ngăn được việc này, vì toàn bộ cơ sở dữ liệu gói cũng bị thay thế.

## Tính năng

| Tính năng | Mô tả |
|---|---|
| Cài trong thư mục home | Đặt `tailscale` / `tailscaled` vào `~/.local/bin` (tự nhận diện amd64 / arm64) |
| Giữ lại state | Cố định `--state` / `--statedir` tại `~/.local/share/tailscale` (`700`, tệp state là `600`) |
| Khởi động lũy đẳng | Nếu `tailscaled` đang chạy, chỉ hiển thị tiến trình đang chạy rồi thoát |
| Dự phòng TUN → userspace | Ở môi trường không khởi động được với TUN, chạy lại với `--tun=userspace-networking` |
| Giám sát | `tailscale-keepalive` kiểm tra mỗi 20 giây, khởi động lại `tailscaled` nếu nó dừng và giảm khả năng bị kernel tắt khi hết bộ nhớ |
| Không chiếm quyền DNS | Lần `up` đầu tiên dùng `--accept-dns=false` |

## Vị trí tệp

| Đường dẫn | Vai trò |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Tệp nhị phân chính thức |
| `~/.local/share/tailscale/` | State của node (**thông tin bí mật**) |
| `~/bin/start-tailscale` | Script khởi động và khôi phục |
| `~/bin/tailscale-keepalive` | Giám sát |
| `~/bin/npm-sh` | Shell npm tùy chọn, đồng thời khởi động phần giám sát |
| `/var/run/tailscale/tailscaled.sock` | Socket (thuộc phía hệ điều hành, được tạo lại mỗi lần) |
| `/tmp/tailscaled.log` | Nhật ký |

## Cài đặt lần đầu và xác thực

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # hoặc: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Mở URL đăng nhập được hiển thị và phê duyệt máy này
```

## Sau khi cập nhật hệ điều hành (một lệnh)

```bash
~/bin/tailscale-keepalive
```

State vẫn còn nên không cần xác thực lại. Chỉ chạy lại `up` nếu khóa của node đã hết hạn hoặc bị xóa. Lệnh hiển thị `tailscale: Running` khi Tailscale đã dùng được và có thể chạy an toàn bất cứ lúc nào.

## Tự khởi động

Máy tính này không có systemd và cũng không có hook khởi động cho người dùng. Với `./install.sh --autostart`, dòng `script-shell=~/bin/npm-sh` (ghi bằng đường dẫn đầy đủ) được thêm vào `~/.npmrc`. Khi một bot thức dậy, các trình kết nối dựa trên npm của nó khởi động và khởi động luôn phần giám sát. Tailscale vẫn tắt cho đến khi một bot có trình kết nối như vậy thức dậy. Thiết lập này áp dụng cho mọi lệnh `npm` / `npx`; để hoàn tác, hãy xóa dòng đó.

## Bảo mật và quyền riêng tư

- `tailscaled.state` chứa khóa riêng tư của node. **Tuyệt đối không commit hoặc chia sẻ tệp này** (đã có trong `.gitignore`).
- Không dán khóa xác thực, URL đăng nhập, tên tailnet hoặc IP Tailscale vào repo hay nhật ký.
- `tailscaled` chạy bằng `sudo`. Lưu ý rằng các agent khác trên máy tính dùng chung cũng có thể dùng các tuyến mạng của node này.
- Hãy xem thông tin bảo mật của Tailscale trước khi chuyển sang phiên bản mới hơn.

## Giấy phép

[MIT](../../LICENSE)
