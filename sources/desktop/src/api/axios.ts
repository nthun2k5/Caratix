import axios from 'axios'
import { useAuthStore } from '../stores/auth.ts'

/**
 * Cấu hình Axios Instance để gọi API tập trung
 */
const api = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL,
  timeout: 10000,
  headers: {
    'Content-Type': 'application/json',
    'Accept': 'application/json'
  }
})

// Bộ lọc yêu cầu (Request Interceptor)
api.interceptors.request.use(
  (config) => {
    const authStore = useAuthStore()
    const token = authStore.token
    
    // Nếu có Token trong RAM, tự động gắn vào Header Authorization
    if (token && config.headers) {
      config.headers.Authorization = `Bearer ${token}`
    }
    return config
  },
  (error) => Promise.reject(error)
)

// Bộ lọc phản hồi (Response Interceptor)
api.interceptors.response.use(
  (response) => response.data, // Trả về trực tiếp dữ liệu (data) thay vì toàn bộ object response
  (error) => {
    // Xử lý tập trung lỗi 401 (Hết hạn Token hoặc Token không hợp lệ)
    if (error.response && error.response.status === 401) {
      const authStore = useAuthStore()
      authStore.clearAll()
      window.location.href = '/login' // Đẩy người dùng về trang đăng nhập
    }
    return Promise.reject(error)
  }
)

export default api
