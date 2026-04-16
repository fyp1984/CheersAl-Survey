<template>
  <div class="top-nav">
    <div class="left">
      <div class="brand-lockup" @click="router.push({ name: 'survey' })">
        <img class="logo-img" src="/imgs/CheersAI-Logo.png" alt="CheersAI" />
        <div class="brand-copy">
          <strong>CheersAI Survey</strong>
          <span>智能问卷与调研工作台</span>
        </div>
      </div>
      <el-menu router default-active-index="survey" class="el-menu-demo" mode="horizontal">
        <el-menu-item index="survey">
          <router-link :to="{ name: 'survey' }">问卷列表</router-link>
        </el-menu-item>
        <el-menu-item index="download">
          <router-link :to="{ name: 'download' }">下载中心</router-link>
        </el-menu-item>
      </el-menu>
    </div>
    <div class="login-info">
      <span class="welcome">您好，{{ userInfo?.username }}</span>
      <img class="login-info-img" src="/imgs/CheersAI-Logo.png" alt="CheersAI" />
      <span class="logout" @click="handleLogout">退出</span>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useUserStore } from '@/management/stores/user'
import { computed } from 'vue'
import { useRouter } from 'vue-router'
const router = useRouter()

const userStore = useUserStore()
const userInfo = computed(() => {
  return userStore.userInfo
})

const handleLogout = () => {
  userStore.logout()
  router.replace({ name: 'login' })
}
</script>

<style lang="scss" scoped>
.top-nav {
  background: rgba(255, 255, 255, 0.94);
  color: #2A3447;
  padding: 0 24px;
  height: 72px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  box-shadow: 0 16px 32px rgba(17, 26, 44, 0.06);
  border-bottom: 1px solid rgba(220, 231, 255, 0.95);
  backdrop-filter: blur(18px);

  .left {
    display: flex;
    align-items: center;
    width: calc(100% - 230px);
    gap: 24px;
  }

  .brand-lockup {
    display: flex;
    align-items: center;
    gap: 14px;
    min-width: 240px;
    cursor: pointer;
  }

  .logo-img {
    width: 44px;
    height: 44px;
    border-radius: 14px;
    box-shadow: 0 12px 28px rgba(18, 64, 210, 0.16);
    flex-shrink: 0;
  }

  .brand-copy {
    display: flex;
    flex-direction: column;
    line-height: 1.25;

    strong {
      font-size: 16px;
      color: #0B1220;
      font-weight: 600;
    }

    span {
      font-size: 12px;
      color: #667085;
    }
  }

  .el-menu {
    width: 100%;
    height: 72px;
    border: none !important;
    background: transparent;

    :deep(.el-menu-item) {
      height: 72px;
      line-height: 72px;
      color: #667085;
      font-weight: 500;
    }

    :deep(.el-menu-item.is-active) {
      color: $primary-color;
      border-bottom-color: $primary-color;
    }

    .router-link-active {
      color: $primary-color;
    }
  }

  .login-info {
    display: flex;
    align-items: center;
    gap: 12px;

    .welcome {
      color: #2A3447;
    }

    .login-info-img {
      height: 34px;
      width: 34px;
      border-radius: 12px;
      box-shadow: 0 10px 24px rgba(18, 64, 210, 0.12);
    }

    .logout {
      color: #1240D2;
      font-weight: 600;
      padding: 10px 14px;
      border-radius: 999px;
      background: rgba(239, 244, 255, 0.88);
    }
  }

  span {
    cursor: pointer;
  }
}
</style>
