import api from '../api/axios.ts'
import type { LoginRequest, LoginResponse, UserProfile } from '../types/auth.types.ts'
import { useAuthStore } from '../stores/auth.ts'

class AuthService {
  async login(credentials: LoginRequest): Promise<LoginResponse> {
    return api.post('/auth/login', credentials)
  }

  async getProfile(): Promise<UserProfile> {
    return api.get('/auth/profile')
  }

  logout() {
    const authStore = useAuthStore()
    authStore.clearAll()
  }

  setToken(token: string) {
    const authStore = useAuthStore()
    authStore.setToken(token)
  }

  getToken() {
    const authStore = useAuthStore()
    return authStore.token
  }
}

export const authService = new AuthService()
