import { createApp } from 'vue'
import { createPinia } from 'pinia'
import plainText from './directive/plainText'
import safeHtml from './directive/safeHtml'

import App from './App.vue'
import router from './router'

const hideShell = () => {
  const shell = document.getElementById('survey-shell')
  if (!shell) {
    return
  }

  shell.classList.add('is-hidden')
  window.setTimeout(() => {
    shell.remove()
  }, 120)
}

const pinia = createPinia()
const app = createApp(App)

app.use(pinia)
app.use(router)

app.use(plainText)
app.use(safeHtml)

app.mount('#app')
window.requestAnimationFrame(() => {
  hideShell()
})
