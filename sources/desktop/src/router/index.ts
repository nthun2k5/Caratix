import { createRouter, createWebHashHistory } from 'vue-router'
import { authService } from '../services/auth.service.ts'
import { useAuthStore } from '../stores/auth.ts'
import LoginView from '../views/LoginView.vue'
import HomeView from '../views/HomeView.vue'

const router = createRouter({
  // Sử dụng Hash History để đảm bảo ổn định trên ứng dụng Desktop (Tauri)
  history: createWebHashHistory(),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: LoginView
    },
    {
      path: '/',
      name: 'home',
      component: HomeView
    }
  ]
})

// Bộ lọc bảo vệ tuyến đường (Navigation Guard)
router.beforeEach(async (to, from, next) => {
  const authStore = useAuthStore()
  
  // 1. Kiểm tra nếu đã có Token trong RAM Store
  if (authStore.token) {
    if (to.name === 'login') return next({ name: 'home' })
    return next()
  }

  // 2. Cơ chế Auto-login: Nếu chưa có Token nhưng có Tài khoản/Mật khẩu lưu trong máy
  if (authStore.savedEmail && authStore.savedPassword) {
    try {
      // Gọi API đăng nhập ngầm để lấy Token mới
      const response = await authService.login({
        email: authStore.savedEmail,
        password: authStore.savedPassword
      })
      
      // Lưu Token mới vào RAM
      authStore.setToken(response.access_token)
      
      // Cho phép vào Dashboard nếu đang cố truy cập trang login hoặc trang chủ
      if (to.name === 'login') return next({ name: 'home' })
      return next()
    } catch (err) {
      // Nếu auto-login thất bại (mật khẩu đổi, tài khoản bị khóa...) -> Xóa trắng thông tin
      authStore.clearAll()
    }
  }

  // 3. Nếu không có Token và không thể Auto-login -> Bắt buộc về trang Login
  if (to.name !== 'login') {
    next({ name: 'login' })
  } else {
    next()
  }
})

export default router
