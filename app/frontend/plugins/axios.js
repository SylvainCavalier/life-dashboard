// Axios configuration for Rails integration
import axios from 'axios'

// Create axios instance with base configuration
const apiClient = axios.create({
  baseURL: '/api',
  timeout: 10000,
  headers: {
    'Content-Type': 'application/json',
    'Accept': 'application/json'
  }
})

// Get CSRF token from Rails meta tag
function getCSRFToken() {
  const token = document.querySelector('meta[name="csrf-token"]')
  return token ? token.getAttribute('content') : null
}

// Le jeton du <meta> appartient a la session qui a servi la page. Si elle a ete
// remplacee (webapp iPhone restauree sans rechargement, session recreee par le
// cookie « se souvenir de moi »), les GET passent mais tout POST repond 422.
// On va chercher le jeton de la session courante et on met le <meta> a jour :
// tous les lecteurs du <meta> (DirectUpload, fetch des pages, formulaires) en profitent.
let refreshing = null
export function refreshCSRFToken() {
  refreshing ||= axios.get('/api/csrf_token', { headers: { Accept: 'application/json' }, timeout: 10000 })
    .then(({ data }) => {
      if (!data?.token) return null
      let meta = document.querySelector('meta[name="csrf-token"]')
      if (!meta) {
        meta = document.createElement('meta')
        meta.setAttribute('name', 'csrf-token')
        document.head.appendChild(meta)
      }
      meta.setAttribute('content', data.token)
      return data.token
    })
    .catch(() => null)
    .finally(() => { refreshing = null })
  return refreshing
}

// Retour sur l'app apres un passage en arriere-plan (ou restauration depuis le
// cache de navigation) : jeton rafraichi d'avance, avant le premier envoi.
const HIDDEN_REFRESH_AFTER = 60 * 1000
let hiddenSince = null
if (typeof document !== 'undefined') {
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'hidden') {
      hiddenSince = Date.now()
    } else if (hiddenSince && Date.now() - hiddenSince > HIDDEN_REFRESH_AFTER) {
      hiddenSince = null
      refreshCSRFToken()
    }
  })
  window.addEventListener('pageshow', (event) => {
    if (event.persisted) refreshCSRFToken()
  })
}

const isStaleCSRF = (error) =>
  error.response?.status === 422 && error.response?.data?.code === 'invalid_csrf_token'

// Request interceptor - add CSRF token to all requests
apiClient.interceptors.request.use(
  (config) => {
    // Add CSRF token for Rails
    const csrfToken = getCSRFToken()
    if (csrfToken) {
      config.headers['X-CSRF-Token'] = csrfToken
    }

    // Uniquement en dev : en production ces logs deverseraient le contenu des
    // reponses (IBAN, profil sante, mots de passe reveles) dans la console.
    if (import.meta.env.DEV) {
      console.log(`🚀 ${config.method?.toUpperCase()} ${config.url}`, config.data || config.params)
    }
    return config
  },
  (error) => {
    console.error('❌ Request error:', error)
    return Promise.reject(error)
  }
)

// Response interceptor - handle common responses
apiClient.interceptors.response.use(
  (response) => {
    if (import.meta.env.DEV) {
      console.log(`✅ ${response.config.method?.toUpperCase()} ${response.config.url}`, response.data)
    }
    return response
  },
  async (error) => {
    // Jeton CSRF perime : un seul nouvel essai avec le jeton de la session courante.
    if (isStaleCSRF(error) && error.config && !error.config._csrfRetried) {
      const token = await refreshCSRFToken()
      if (token) {
        error.config._csrfRetried = true
        error.config.headers['X-CSRF-Token'] = token
        return apiClient.request(error.config)
      }
    }

    console.error('❌ Response error:', import.meta.env.DEV ? (error.response?.data || error.message) : error.message)
    
    // Handle common HTTP errors
    if (error.response) {
      switch (error.response.status) {
        case 401:
          // Session Devise expiree ou absente : retour a la page de connexion.
          if (window.location.pathname !== '/users/sign_in') {
            window.location.href = '/users/sign_in'
          }
          break
        case 403:
          // Forbidden
          console.warn('Access forbidden:', error.response.data)
          break
        case 422:
          // Validation errors (Rails standard)
          console.warn('Validation errors:', error.response.data)
          break
        case 500:
          // Server error
          console.error('Server error:', error.response.data)
          break
      }
    } else if (error.request) {
      // Network error
      console.error('Network error - check your connection')
    }
    
    return Promise.reject(error)
  }
)

// Create a simple client for non-API requests (Rails forms, etc.)
const railsClient = axios.create({
  timeout: 10000,
  headers: {
    'Content-Type': 'application/x-www-form-urlencoded',
    'Accept': 'text/html,application/xhtml+xml'
  }
})

// Add CSRF token to Rails client too
railsClient.interceptors.request.use((config) => {
  const csrfToken = getCSRFToken()
  if (csrfToken) {
    config.headers['X-CSRF-Token'] = csrfToken
  }
  return config
})

export { apiClient, railsClient }
export default apiClient
