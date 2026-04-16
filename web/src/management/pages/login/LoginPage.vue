<template>
  <div
    class="login-page"
    :style="{
      background: 'radial-gradient(circle at top left, rgba(43, 98, 240, 0.22), transparent 34%), linear-gradient(135deg, #eff4ff 0%, #f9fafb 52%, #ffffff 100%)'
    }"
  >
    <div class="login-top">
      <img class="brand-mark" src="/imgs/CheersAI-Logo.png" alt="CheersAI" />
      <div class="brand-copy">
        <strong>CheersAI Survey</strong>
        <span>您好，请登录问卷控制台</span>
      </div>
    </div>
    <div class="login-box">
      <el-form
        :model="formData"
        :rules="rules"
        ref="formDataRef"
        label-width="100px"
        class="login-form"
        @submit.prevent
      >
        <el-form-item label="账号" prop="name">
          <el-input v-model="formData.name" size="large"></el-input>
        </el-form-item>

        <el-form-item label="密码" prop="password">
          <el-input type="password" v-model="formData.password" size="large"></el-input>
        </el-form-item>

        <el-form-item label="" v-if="passwordStrength">
          <span
            class="strength"
            v-for="item in 3"
            :key="item"
            :style="{ backgroundColor: strengthColor[item - 1][passwordStrength] }"
          ></span>
        </el-form-item>

        <el-form-item v-if="requireCaptcha" label="验证码" prop="captcha">
          <div class="captcha-wrapper">
            <el-input style="width: 280px" v-model="formData.captcha" size="large"></el-input>
            <div class="captcha-img" @click="refreshCaptcha" v-html="captchaImgData"></div>
          </div>
        </el-form-item>

        <el-form-item class="button-group">
          <el-button
            :loading="pending.register"
            class="button register-button"
            @click="submitForm('register')"
          >
            注册
          </el-button>
          <el-button
            :loading="pending.login"
            size="small"
            type="primary"
            class="button"
            @click="submitForm('login')"
          >
            登录
          </el-button>
        </el-form-item>

        <div class="wechat-login-wrapper">
          <el-divider>其他登录方式</el-divider>
          <div class="wechat-icon" @click="handleWechatLogin">
            <img src="/imgs/icons/wechat.svg" alt="微信登录" width="40" />
          </div>
        </div>
      </el-form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref, reactive } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import { ElMessage } from 'element-plus'
import 'element-plus/theme-chalk/src/message.scss'

import { debounce } from 'lodash-es'

import { getPasswordStrength, login, register, loginByWechat } from '@/management/api/auth'
import { refreshCaptcha as refreshCaptchaApi } from '@/management/api/captcha'
import { CODE_MAP } from '@/management/api/base'
import { useUserStore } from '@/management/stores/user'
import { buildAppUrl, isLocalRuntime } from '@/utils/runtimeBase'

const route = useRoute()
const router = useRouter()

interface FormData {
  name: string
  password: string
  captcha: string
  captchaId: string
}

interface Pending {
  login: boolean
  register: boolean
}

const formData = reactive<FormData>({
  name: '',
  password: '',
  captcha: '',
  captchaId: ''
})

const requireCaptcha = !isLocalRuntime()

// 每个滑块不同强度的颜色，索引0对应第一个滑块
const strengthColor = reactive([
  {
    Strong: '#67C23A',
    Medium: '#ebb563',
    Weak: '#f78989'
  },
  {
    Strong: '#67C23A',
    Medium: '#ebb563',
    Weak: '#1B4FE4'
  },
  {
    Strong: '#67C23A',
    Medium: '#1B4FE4',
    Weak: '#1B4FE4'
  }
])

// 密码内容校验
const passwordValidator = (_: any, value: any, callback: any) => {
  if (!value) {
    callback(new Error('请输入密码'))
    passwordStrength.value = undefined
    return
  }

  if (value.length < 6 || value.length > 16) {
    callback(new Error('长度在 6 到 16 个字符'))
    passwordStrength.value = undefined
    return
  }

  if (!/^[a-zA-Z0-9!@#$%^&*()_+\-=[\]{};':"\\|,.<>/?]+$/.test(value)) {
    callback(new Error('只能输入数字、字母、特殊字符'))
    passwordStrength.value = undefined
    return
  }
  passwordStrengthHandle(value)
  callback()
}

const passwordStrengthHandle = async (value: string) => {
  const res: any = await getPasswordStrength(value)
  if (res.code === CODE_MAP.SUCCESS) {
    passwordStrength.value = res.data
  }
}

const rules = {
  name: [
    { required: true, message: '请输入账号', trigger: 'blur' },
    {
      min: 3,
      max: 10,
      message: '长度在 3 到 10 个字符',
      trigger: 'blur'
    }
  ],
  password: [{ required: true, validator: debounce(passwordValidator, 500), trigger: 'change' }],
  captcha: requireCaptcha
    ? [
    {
      required: true,
      message: '请输入验证码',
      trigger: 'blur'
    }
    ]
    : []
}

onMounted(() => {
  if (requireCaptcha) {
    refreshCaptcha()
  }
  handleWechatCallback()
})

const handleWechatLogin = () => {
  const appid = 'YOUR_WECHAT_APPID' // 请替换为实际的 AppID
  const redirect_uri = encodeURIComponent(buildAppUrl('login'))
  const state = Math.random().toString(36).slice(2)
  localStorage.setItem('wechat_auth_state', state)

  const url = `https://open.weixin.qq.com/connect/qrconnect?appid=${appid}&redirect_uri=${redirect_uri}&response_type=code&scope=snsapi_login&state=${state}#wechat_redirect`
  window.location.href = url
}

const handleWechatCallback = async () => {
  const code = route.query.code as string
  const state = route.query.state as string

  if (code && state) {
    const savedState = localStorage.getItem('wechat_auth_state')
    if (state !== savedState) {
      ElMessage.error('安全校验失败，请重新登录')
      return
    }
    localStorage.removeItem('wechat_auth_state')

    try {
      const res: any = await loginByWechat({ code })
      if (res.code === 200) {
        const userStore = useUserStore()
        userStore.login({
          username: res.data.username,
          token: res.data.token
        })
        ElMessage.success('微信登录成功')
        router.replace({ name: 'survey' })
      } else {
        ElMessage.error(res.errmsg || '微信登录失败')
      }
    } catch (e) {
      ElMessage.error('微信登录失败')
    }
  }
}

const pending = reactive<Pending>({
  login: false,
  register: false
})

const captchaImgData = ref<string>('')
const formDataRef = ref<any>(null)
const passwordStrength = ref<'Strong' | 'Medium' | 'Weak'>()

const submitForm = (type: 'login' | 'register') => {
  formDataRef.value.validate(async (valid: boolean) => {
    if (valid) {
      try {
        const submitTypes = {
          login,
          register
        }
        pending[type] = true
        const res: any = await submitTypes[type]({
          username: formData.name,
          password: formData.password,
          captcha: formData.captcha,
          captchaId: formData.captchaId
        })
        pending[type] = false
        if (res.code !== CODE_MAP.SUCCESS) {
          ElMessage.error(res.errmsg)
          throw new Error('登录/注册失败' + res.errmsg)
        }
        const userStore = useUserStore()
        userStore.login({
          username: res.data.username,
          token: res.data.token
        })
        let redirect: any = {
          name: 'survey'
        }
        if (route.query.redirect) {
          redirect = decodeURIComponent(route.query.redirect as string)
        }
        router.replace(redirect)
      } catch (error) {
        pending[type] = false
      }
      return true
    } else {
      return false
    }
  })
}

const refreshCaptcha = async () => {
  try {
    const res: any = await refreshCaptchaApi({
      captchaId: formData.captchaId
    })
    if (res.code === 200) {
      const { id, img } = res.data
      formData.captchaId = id
      captchaImgData.value = img
    }
  } catch (error) {
    ElMessage.error('获取验证码失败')
  }
}
</script>

<style lang="scss" scoped>
.login-page {
  overflow: hidden;
  height: 100vh;

  .login-top {
    color: #4a4c5b;
    height: 72px;
    background: rgba(255, 255, 255, 0.88);
    padding: 0 28px;
    display: flex;
    justify-content: flex-start;
    align-items: center;
    gap: 14px;
    border-bottom: 1px solid rgba(220, 231, 255, 0.86);
    backdrop-filter: blur(18px);

    .brand-mark {
      width: 42px;
      height: 42px;
      border-radius: 14px;
      background: url('/imgs/CheersAI-Logo.png') center / cover no-repeat;
      box-shadow: 0 14px 28px rgba(18, 64, 210, 0.18);
      flex-shrink: 0;
    }

    .brand-mark::before,
    .brand-mark::after {
      display: none;
    }

    .brand-copy {
      display: flex;
      flex-direction: column;
      gap: 2px;

      strong {
        color: #0b1220;
        font-size: 17px;
        font-weight: 600;
        line-height: 1.2;
      }

      span {
        color: #667085;
        font-size: 13px;
        line-height: 1.4;
      }
    }
  }

  .login-box {
    display: flex;
    align-items: center;
    justify-content: center;
    height: 100%;
    width: 100%;
    padding: 40px 20px 88px;
  }

  .login-form {
    border-radius: 28px;
    padding: 48px 54px 40px 0;
    background: rgba(255, 255, 255, 0.94);
    border: 1px solid rgba(220, 231, 255, 0.92);
    box-shadow: 0 32px 64px rgba(17, 26, 44, 0.12);
    margin-top: -72px;
    width: 620px;

    .button-group {
      margin-top: 40px;
    }

    .button {
      width: 204px;
      height: 46px;
      font-size: 14px;
    }

    .register-button {
      border-color: #b8ccff;
      color: #1240d2;
      background: #eff4ff;
    }

    :deep(.el-form-item__label) {
      color: #2a3447;
      font-weight: 600;
    }
  }

  .tips {
    color: #999;
    position: fixed;
    bottom: 15px;
    text-align: center;
    margin-left: 50%;
    transform: translateX(-50%);
  }

  .captcha-wrapper {
    display: flex;
    align-items: center;
    .captcha-img {
      height: 40px;
      cursor: pointer;
      :deep(> svg) {
        max-height: 40px;
        width: 120px;
        margin-left: 20px;
      }
    }
  }

  .strength {
    display: inline-block;
    width: 30%;
    height: 6px;
    border-radius: 8px;
    background: red;
    &:not(:first-child) {
      margin-left: 8px;
    }
  }

  .wechat-login-wrapper {
    margin-top: 28px;
    text-align: center;
    
    .wechat-icon {
      cursor: pointer;
      display: inline-block;
      padding: 12px;
      border-radius: 18px;
      background: rgba(239, 244, 255, 0.84);
      transition:
        opacity 0.3s,
        transform 0.16s ease,
        box-shadow 0.16s ease;
      
      &:hover {
        opacity: 0.8;
        transform: translateY(-2px);
        box-shadow: 0 14px 28px rgba(18, 64, 210, 0.14);
      }
    }
  }
}
</style>
