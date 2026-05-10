# Orinox Project

Hệ thống quản lý Orinox gồm các thành phần:
- **Backend**: NestJS API (Port 8080).
- **Desktop**: Ứng dụng Desktop chạy bằng Tauri + Vue 3.

## Các tính năng đã hoàn thiện

### 🔐 Xác thực & Bảo mật (Desktop)
- **Auto-Relogin**: Tự động đăng nhập lại khi mở app nếu đã có tài khoản/mật khẩu lưu sẵn.
- **RAM Storage (Pinia)**: Token và thông tin nhạy cảm được quản lý trong bộ nhớ RAM, đảm bảo an toàn phiên làm việc.
- **Navigation Guards**: Bảo vệ các tuyến đường (routes), tự động chuyển hướng người dùng dựa trên trạng thái đăng nhập.

### 📝 Hệ thống Logging (Chuyên nghiệp)
- **Backend Logging**: Tự động ghi lại mọi yêu cầu API (Method, URL, Status, Time) vào file log theo ngày.
- **Desktop Exception Logging**: Ghi log từ Frontend xuống hệ thống file thông qua Rust Backend, lưu trữ tại thư mục `/exception`.
- **Daily Rotation**: File log tự động xoay vòng và đặt tên theo ngày (YYYY-MM-DD.log).

## Cấu trúc thư mục

```
/Orinox
  /sources
    /backend      # API NestJS
    /desktop      # Frontend Tauri + Vue
  /exception      # Log ứng dụng Desktop
  /md             # Tài liệu hướng dẫn
```

## Hướng dẫn cài đặt

### 1. Backend
Di chuyển vào thư mục `sources/backend`:
```bash
npm install
npm run start:dev
```

### 2. Desktop
Di chuyển vào thư mục `sources/desktop`:
```bash
npm install
npm run tauri dev
```

## Build ứng dụng Desktop (Production)
```bash
npm run tauri build
```
