import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useAuthStore = defineStore('auth', () => {
  // Biến token chỉ tồn tại trong bộ nhớ RAM (mất khi tắt app)
  const token = ref<string | null>(null)
  
  // Thông tin đăng nhập được lưu bền vững ở LocalStorage (tự động điền/auto-login)
  const savedEmail = ref(localStorage.getItem('saved_email') || '')
  const savedPassword = ref(localStorage.getItem('saved_password') || '')

  // Lưu token vào RAM
  const setToken = (newToken: string) => {
    token.value = newToken
  }

  // Lưu thông tin đăng nhập vào cả RAM và Ổ cứng (LocalStorage)
  const setCredentials = (email: string, pass: string) => {
    savedEmail.value = email
    savedPassword.value = pass
    localStorage.setItem('saved_email', email)
    localStorage.setItem('saved_password', pass)
  }

  // Xóa sạch toàn bộ thông tin (dùng khi Logout)
  const clearAll = () => {
    token.value = null
    savedEmail.value = ''
    savedPassword.value = ''
    localStorage.removeItem('saved_email')
    localStorage.removeItem('saved_password')
  }

  return {
    token,
    savedEmail,
    savedPassword,
    setToken,
    setCredentials,
    clearAll
  }
})
