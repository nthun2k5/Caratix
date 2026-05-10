export interface LoginRequest {
  email: string
  password: string
}

export interface LoginResponse {
  access_token: string
  user: UserProfile
}

export interface UserProfile {
  id: string
  username: string
  email: string
  fullName?: string
  role?: string
}
