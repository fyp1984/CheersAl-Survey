const rawBase = import.meta.env.BASE_URL || '/'

export const basePath = rawBase.endsWith('/') ? rawBase : `${rawBase}/`

export const withBase = (path = '') => {
  const cleanPath = path.replace(/^\/+/, '')
  return cleanPath ? `${basePath}${cleanPath}` : basePath
}

export const apiBase = withBase('api')

export const buildAppUrl = (path = '') => {
  const cleanPath = path.replace(/^\/+/, '')
  const root = `${window.location.origin}${basePath}`
  return new URL(cleanPath, root).toString()
}
