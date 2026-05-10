<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { authService } from '../services/auth.service.ts'
import { useAuthStore } from '../stores/auth.ts'
import { createLogger } from '../utils/logger.ts'

const authStore = useAuthStore()
const logger = createLogger('LoginView')
const router = useRouter()

const email = ref('')
const password = ref('')
const isLoading = ref(false)
const errorMessage = ref('')

const handleLogin = async () => {
  try {
    isLoading.value = true
    errorMessage.value = ''
    
    const response = await authService.login({
      email: email.value,
      password: password.value
    })
    
    authStore.setCredentials(email.value, password.value)
    authStore.setToken(response.access_token)
    
    router.push('/')
  } catch (error: any) {
    logger.error(`Login failed: ${error.message || error}`)
    errorMessage.value = error.message || 'Đăng nhập thất bại. Vui lòng kiểm tra lại.'
  } finally {
    isLoading.value = false
  }
}
</script>

<template>
  <div class="login-container">
    <div class="background-blobs">
      <div class="blob blob-1"></div>
      <div class="blob blob-2"></div>
      <div class="blob blob-3"></div>
    </div>
    
    <div class="login-card">
      <div class="logo-section">
        <div class="logo-icon">O</div>
        <h1>Orinox</h1>
        <p>Welcome back, please login to your account</p>
      </div>

      <form @submit.prevent="handleLogin" class="login-form">
        <div class="input-group">
          <label for="email">Email</label>
          <div class="input-wrapper">
            <span class="icon">📧</span>
            <input 
              type="email" 
              id="email" 
              v-model="email" 
              placeholder="Enter your email"
              required
            />
          </div>
        </div>

        <div class="input-group">
          <label for="password">Password</label>
          <div class="input-wrapper">
            <span class="icon">🔒</span>
            <input 
              type="password" 
              id="password" 
              v-model="password" 
              placeholder="Enter your password"
              required
            />
          </div>
        </div>

        <div class="form-actions">
          <label class="checkbox-label">
            <input type="checkbox" />
            <span>Remember me</span>
          </label>
          <a href="#" class="forgot-password">Forgot password?</a>
        </div>

        <div v-if="errorMessage" style="color: red; font-size: 14px; margin-bottom: 10px;">
          {{ errorMessage }}
        </div>

        <button type="submit" class="login-button" :disabled="isLoading">
          <span>{{ isLoading ? 'Processing...' : 'Sign In' }}</span>
          <div class="button-glow"></div>
        </button>
      </form>

      <div class="login-footer">
        <p>Don't have an account? <a href="#">Contact Admin</a></p>
      </div>
    </div>
  </div>
</template>