## Điểm vào hiện hành — 01/11/2026

Khi đổi tài khoản/agent, đọc [bàn giao](../../TransConnect-Docs/00-project/agent-handoff.md) và checkpoint `agent-current-state` trong progress-tracker Docs trước các mục lịch sử bên dưới. Kiểm tra source/Git thực tế: nhiều module/feature mới chưa commit; không reset/clean hoặc coi HEAD là toàn bộ code. Các ghi chú “chưa code/chưa import/Driver không đổi” cũ không ghi đè checkpoint mới. Hướng dẫn chung ở [AGENTS workspace](../../AGENTS.md).

# Customer frontend

- Locations 27/10 đã được người dùng giao triển khai: Tài khoản → Địa chỉ đã lưu, feature riêng và composition tại CustomerShell; flutter_map 8.2.2/latlong2 0.9.1/url_launcher 6.3.2. Giữ tọa độ tùy chọn khi lưu, xác nhận rõ khi có vị trí; nhập tay dự phòng. Địa giới toàn quốc, dữ liệu riêng chính chủ; xem setup Backend và contract Docs. Kết quả kiểm chứng ở tracker, chưa nghiệm thu DB/tiles/thiết bị thật.
- Đọc [ARCHITECTURE.md](ARCHITECTURE.md), [Docs](../../TransConnect-Docs/AGENTS.md) và câu trả lời hiện hành trước thay đổi. Giữ nguyên design system/nghiệp vụ/API đã chốt; không tự thêm chức năng hoặc đổi nhóm tài khoản.
- Thực thi ranh giới app/core/features/shared trong ARCHITECTURE; app compose, feature sở hữu model/data/controller/presentation, core không phụ thuộc feature. Không thêm HTTP/token logic vào widget.
- Cập nhật 20/10: Account đã có sửa tên/SĐT, đổi mật khẩu hiện tại và avatar qua Cloudinary; image_picker 1.2.2 chỉ ở UI, multipart/binary trong core dùng guard generation/refresh. Không đưa cloud secret vào app. Đổi password thành công xóa phiên; lỗi currentPassword 400 giữ phiên. Kiểm chứng và giới hạn live ở tracker Docs; đọc current-test trước thay contract.
- Giữ public auth contract cho màn hình account/home; nghiệp vụ khác phối hợp qua app. Không import source giữa repo.
- Kiểm tra format, analyze và test bằng scripts/Check.ps1. Thay network/session phải kiểm tra list/null/field errors, refresh đồng thời, logout và account switch; thay UI phải kiểm tra state và màn hình nhỏ liên quan.
- Không commit token, .env thật, log dữ liệu cá nhân, build/cache. Cập nhật README/ARCHITECTURE nếu đổi cấu trúc/lệnh; bằng chứng/backlog chỉ ở progress-tracker Docs.

## Quy trình theo nhánh — 21/10

Đọc [roadmap](../../TransConnect-Docs/00-project/roadmap.md) trước khi làm. Ghi đề xuất trong tracker: mã gói, nhánh/base/target, dependency A → B và WRITE/READ/VERIFY/GENERATED; câu hỏi theo Q-<GÓI>-<SỐ> trong Q&A, không tạo file hỏi riêng. Cập nhật phạm vi file trước khi sửa ngoài kế hoạch. PR dùng .github/pull_request_template.md; giữ test delta và bộ SHA liên repo. Ngày 04/11/2026, theo yêu cầu chủ dự án, nội dung nhánh chore/fnd-00-delivery-workflow của repo này đã được tạo lại thành commit 2df203b trên main và nhánh đã bị xóa; nhánh hiện hành là main. Việc này không đồng nghĩa FND-00 đã nghiệm thu. Không tự mở nhánh tương lai hoặc merge/push khi chủ dự án chưa yêu cầu.

- FE-APPS-06 01/11: user đã giao cả Customer/Driver tìm địa điểm + redesign, chọn “Điểm đến dẫn lối”. `features/places` dùng điểm VieGo `/locations/shared`, `shared/map_actions` mở tọa độ ngoài; không đổi accountGroup hoặc tự tạo Trip/Booking. Hướng này thay giới hạn Driver chưa có Locations trong ghi chú cũ. PRODUCT/DESIGN và sidecar là tài liệu thiết kế hiện hành; preview fixture không thuộc production bootstrap.
