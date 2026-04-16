<template>
  <div :class="['nav-header', `${boxShadow ? 'box-shadow' : null}`]">
    <div class="left">
      <div class="logo" @click="toHomePage">
        <img class="logoImg" :src="img" alt="CheersAI" />
        <span class="logoText">CheersAI Survey</span>
      </div>
      <div class="return no-logo-return icon-fanhui" @click="onBack">返回</div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useRouter } from 'vue-router'

interface Props {
  boxShadow?: boolean
}

withDefaults(defineProps<Props>(), {
  boxShadow: true,
})

const img = '/imgs/CheersAI-Logo.png'

const router = useRouter()

const onBack = () => {
  router.go(-1)
}

const toHomePage = () => {
  router.push({
    name: 'survey',
  })
}
</script>

<style lang="scss" scoped>
.nav-header {
  z-index: 99;
  position: relative;
  height: 72px;
  width: 100%;
  display: flex;
  align-items: center;
  justify-content: space-between;
  background: rgba(255, 255, 255, 0.96);
  border-bottom: 1px solid rgba(220, 231, 255, 0.95);

  .left {
    display: flex;
    align-items: center;

    .logo {
      min-width: 230px;
      height: 48px;
      border-right: 1px solid #f2f4f7;
      cursor: pointer;
      display: flex;
      align-items: center;
      gap: 12px;
      padding: 0 20px;

      .logoImg {
        width: 36px;
        height: 36px;
        border-radius: 12px;
      }

      .logoText {
        font-size: 15px;
        color: #0b1220;
        font-weight: 600;
      }
    }

    .return {
      margin-left: 24px;
      line-height: 56px;
      font-size: 18px;
      color: #6e707c;
      position: relative;
      cursor: pointer;

      &::before {
        position: absolute;
        left: -20px;
        bottom: 2px;
        font-weight: 600;
        content: '<';
      }
    }

    .no-logo-return {
      left: 20px;
    }
  }
}

.box-shadow {
  box-shadow: 0 10px 28px rgba(17, 26, 44, 0.06);
}
</style>
