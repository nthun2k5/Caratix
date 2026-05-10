use std::fs::{OpenOptions, create_dir_all};
use std::io::Write;
use std::path::PathBuf;
use chrono::Local;

// Lệnh ghi Log xuống file hệ thống (Được gọi từ Frontend)
#[tauri::command]
fn save_log(level: String, context: String, message: String) -> Result<(), String> {
    let now = Local::now();
    let date = now.format("%Y-%m-%d").to_string();
    let timestamp = now.format("%Y-%m-%d %H:%M:%S").to_string();
    
    // Thư mục lưu log: Chuyển ra thư mục gốc của project (tránh làm reset app khi dev)
    let mut log_path = PathBuf::from("..");
    log_path.push("exception");
    
    // Tự động tạo thư mục nếu chưa tồn tại
    if !log_path.exists() {
        create_dir_all(&log_path).map_err(|e| e.to_string())?;
    }
    
    // Tên file log theo ngày: YYYY-MM-DD.log
    log_path.push(format!("{}.log", date));
    
    // Định dạng dòng log: [Thời gian] [Mức độ] [Vị trí] Nội dung
    let log_entry = format!("[{}] [{}] [{}] {}\n", timestamp, level, context, message);
    
    // Mở file (nếu chưa có thì tạo mới, có rồi thì ghi nối tiếp vào cuối file)
    let mut file = OpenOptions::new()
        .create(true)
        .append(true)
        .open(log_path)
        .map_err(|e| e.to_string())?;
        
    file.write_all(log_entry.as_bytes()).map_err(|e| e.to_string())?;
    
    Ok(())
}

#[tauri::command]
fn greet(name: &str) -> String {
    format!("Hello, {}! You've been greeted from Rust!", name)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .invoke_handler(tauri::generate_handler![greet, save_log])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
