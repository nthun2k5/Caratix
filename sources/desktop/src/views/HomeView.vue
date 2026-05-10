<script setup lang="ts">
import { authService } from '../services/auth.service.ts'
import { useRouter } from 'vue-router'
import { createLogger } from '../utils/logger.ts'

const logger = createLogger('HomeView')
const router = useRouter()

const handleLogout = () => {
  logger.log('User logging out')
  authService.logout()
  router.push('/login')
}
</script>

<template>
  <div class="home-container">
    <nav class="sidebar">
      <div class="logo">O</div>
      <div class="menu-items">
        <div class="item active">Dashboard</div>
        <div class="item">Users</div>
        <div class="item">Settings</div>
      </div>
      <button @click="handleLogout" class="logout-btn">Logout</button>
    </nav>
    
    <main class="content">
      <header>
        <h1>Welcome to Orinox Dashboard</h1>
        <p>You have successfully logged in.</p>
      </header>
      
      <div class="stats-grid">
        <div class="stat-card">
          <h3>Total Users</h3>
          <p class="value">1,284</p>
        </div>
        <div class="stat-card">
          <h3>Active Sessions</h3>
          <p class="value">42</p>
        </div>
        <div class="stat-card">
          <h3>System Status</h3>
          <p class="value status">Online</p>
        </div>
      </div>
    </main>
  </div>
</template>

<style scoped>
/* Tạm thời để trống hoặc style cơ bản vì bạn chưa cần CSS */
.home-container {
  display: flex;
  height: 100vh;
}
.sidebar {
  width: 240px;
  background: #111;
  color: white;
  padding: 20px;
  display: flex;
  flex-direction: column;
}
.content {
  flex: 1;
  padding: 40px;
  background: #f5f5f5;
  color: #333;
}
.stats-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 20px;
  margin-top: 40px;
}
.stat-card {
  background: white;
  padding: 20px;
  border-radius: 10px;
  box-shadow: 0 2px 10px rgba(0,0,0,0.05);
}
.value {
  font-size: 24px;
  font-weight: bold;
}
</style>
