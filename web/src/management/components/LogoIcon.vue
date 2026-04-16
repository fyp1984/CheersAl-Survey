<template>
  <div class="navbar-main-logo" @click="handleNavigate">
    <img class="brand-logo" src="/imgs/CheersAI-Logo.png" alt="CheersAI" />
    <span class="brand-name">CheersAI Survey</span>
  </div>
</template>
<script setup lang="ts">
import { useRouter } from 'vue-router'

const router = useRouter()

const handleNavigate = () => {
  router.push({ name: 'survey' })
}
</script>
<style lang="scss" scoped>
.navbar-main-logo {
  height: 56px;
  display: inline-flex;
  align-items: center;
  gap: 12px;
  padding: 0 10px;
}

.navbar-main-logo:hover {
  cursor: pointer;
}

.brand-logo {
  width: 34px;
  height: 34px;
  border-radius: 12px;
  box-shadow: 0 12px 28px rgba(18, 64, 210, 0.18);
}

.brand-name {
  font-size: 14px;
  font-weight: 600;
  color: #0b1220;
  letter-spacing: 0.01em;
  white-space: nowrap;
}
</style>
