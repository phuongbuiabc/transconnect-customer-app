# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Khách hàng VieGo lưu địa chỉ cá nhân, tra cứu địa điểm công khai, xem vị trí và mở ứng dụng bản đồ. Tài khoản Customer tách Operator/Driver theo backend.

## Product Purpose

Nền tảng tài khoản và địa điểm cho kết nối vận tải. User xác nhận ngày 01/11/2026: triển khai search trước, redesign cả Customer/Driver và chuẩn bị dữ liệu điểm phục vụ tìm chuyến sau này. Chưa có API Trip/Booking, không dựng đặt chuyến giả.

## Operating Context

Flutter Material 3, http + ChangeNotifier, secure storage; Android emulator là môi trường native hiện có. Repo có iOS/web nhưng chưa có bằng chứng nghiệm thu iOS. Thiết bị điện thoại, sử dụng khi đang di chuyển; ưu tiên chữ rõ và thao tác chạm.

## Capabilities and Constraints

- Giữ đăng nhập/đăng ký/xác thực/reset, sửa tài khoản/avatar/mật khẩu và quyền backend.
- Sổ địa chỉ chính chủ khác địa điểm công khai đã duyệt. Chỉ published locations có id/version mới làm nền chọn điểm cho chuyến về sau.
- Tìm địa điểm công cộng qua nút bấm; kết quả bản đồ cần kiểm tra ghim, tỉnh/phường và xác nhận trước lưu. Không tự gán mã hành chính từ tên bên ngoài.
- Mở bản đồ/chỉ đường dùng đúng tọa độ cuối đã lưu. Không hứa tuyến đường giống nhau giữa các ứng dụng.
- screen → controller → repository → SessionClient; giữ cancellation/generation guard và lỗi khác empty.

## Brand Commitments

VieGo là tên hiển thị; TransConnect là tên kỹ thuật. Giữ đỏ #D3171E và vàng #FFC72C theo Docs; user đã giao redesign cả hai app. Material navigation, 48dp touch targets, native safe areas; không tạo logo chính thức mới.

## Evidence on Hand

ARCHITECTURE.md, source feature và tests; Docs/API Locations, progress tracker/Q&A. Không số liệu chuyến, testimonial hoặc hình ảnh thương hiệu chính thức để tự thêm vào UI.

## Product Principles

1. Tác vụ đang có phải dễ tìm và hoạt động thật.
2. Tọa độ hiển thị, lưu và mở bản đồ dùng cùng nguồn dữ liệu.
3. Không biến địa điểm tìm từ provider thành điểm VieGo đã duyệt.
4. Bằng chứng fixture/native và backend live được ghi riêng.
