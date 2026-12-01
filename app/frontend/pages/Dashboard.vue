<template>
  <div class="min-h-screen bg-gray-50 p-4 sm:p-6">
    <div class="max-w-7xl mx-auto">
      <!-- Header -->
      <div class="mb-6 sm:mb-8 flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 class="text-2xl sm:text-3xl font-bold text-gray-900">Life Dashboard</h1>
          <p class="text-gray-500 mt-1">{{ formattedDate }}</p>
        </div>
        <div class="flex items-center gap-2 flex-shrink-0">
          <a
            href="/account/password"
            class="text-sm text-gray-500 hover:text-gray-800 border border-gray-200 hover:border-gray-300 rounded-lg px-3 py-2 bg-white transition-colors"
          >
            Mot de passe
          </a>
        <!-- Deconnexion : formulaire Rails classique (session Devise, DELETE + CSRF) -->
        <form action="/users/sign_out" method="post">
          <input type="hidden" name="_method" value="delete" />
          <input type="hidden" name="authenticity_token" :value="csrfToken" />
          <button
            type="submit"
            class="text-sm text-gray-500 hover:text-gray-800 border border-gray-200 hover:border-gray-300 rounded-lg px-3 py-2 bg-white transition-colors"
          >
            Se deconnecter
          </button>
        </form>
        </div>
      </div>

      <!-- Bouton d'ouverture du volet To-do (mobile uniquement) -->
      <button
        type="button"
        class="md:hidden fixed left-0 top-1/2 z-30 bg-blue-600 text-white rounded-r-lg shadow-md px-1.5 py-4 text-xs font-medium tracking-wide"
        style="writing-mode: vertical-rl; transform: translateY(-50%) rotate(180deg);"
        aria-label="Ouvrir la to-do list"
        :aria-expanded="todoOpen"
        @click="todoOpen = true"
      >
        To-do
      </button>

      <!-- Fond assombri derriere le volet (mobile) -->
      <transition
        enter-active-class="transition-opacity duration-200"
        enter-from-class="opacity-0"
        leave-active-class="transition-opacity duration-200"
        leave-to-class="opacity-0"
      >
        <div
          v-if="todoOpen"
          class="md:hidden fixed inset-0 z-40 bg-black/40"
          @click="todoOpen = false"
        ></div>
      </transition>

      <div class="flex gap-6">
        <!-- Colonne gauche : Todo List. Sur mobile, volet coulissant depuis la gauche ;
             une seule instance du composant pour ne pas charger les taches deux fois. -->
        <aside
          class="fixed inset-y-0 left-0 z-50 w-[85vw] max-w-sm overflow-y-auto bg-gray-50 p-4 shadow-xl transition-transform duration-200
                 md:static md:z-auto md:w-80 md:max-w-none md:flex-shrink-0 md:overflow-visible md:bg-transparent md:p-0 md:shadow-none md:translate-x-0"
          :class="todoOpen ? 'translate-x-0' : '-translate-x-full'"
        >
          <div class="md:hidden flex justify-end mb-2">
            <button
              type="button"
              class="text-sm text-gray-500 hover:text-gray-800 px-2 py-1"
              aria-label="Fermer la to-do list"
              @click="todoOpen = false"
            >
              Fermer ✕
            </button>
          </div>
          <TodoList />
        </aside>

        <!-- Colonne droite : Modules -->
        <div class="flex-1 min-w-0">
          <!-- Grille de modules -->
          <div class="grid grid-cols-2 lg:grid-cols-3 gap-4">
            <router-link
              v-for="mod in modules"
              :key="mod.name"
              :to="mod.to"
              class="bg-white rounded-xl shadow-sm p-4 sm:p-6 hover:shadow-md hover:-translate-y-0.5 transition-all"
            >
              <div class="text-3xl mb-3">{{ mod.icon }}</div>
              <h2 class="font-semibold text-gray-900">{{ mod.name }}</h2>
              <p class="text-sm text-gray-400 mt-1">{{ mod.subtitle }}</p>
            </router-link>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, watch, onMounted, onBeforeUnmount } from 'vue'
import { useApi } from '../composables/useApi'
import { updateAppBadge } from '../composables/usePushNotifications'
import TodoList from '../components/TodoList.vue'

const { useCrud, get } = useApi()

// Volet To-do sur mobile (sous le breakpoint md, la colonne devient un tiroir)
const todoOpen = ref(false)

const onKeydown = (e) => {
  if (e.key === 'Escape') todoOpen.value = false
}

// Passage en affichage large volet ouvert : on le referme, sinon le blocage du defilement resterait actif
const desktopQuery = window.matchMedia('(min-width: 768px)')
const onBreakpointChange = (e) => {
  if (e.matches) todoOpen.value = false
}

// Bloque le defilement de la page derriere le volet ouvert
watch(todoOpen, (open) => {
  document.body.style.overflow = open ? 'hidden' : ''
})

// Jeton CSRF pose par Rails dans le layout : necessaire au formulaire de
// deconnexion, qui est un POST Rails classique et non un appel axios.
const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content

const counts = ref({
  contacts: 0,
  properties: 0,
  companies: 0,
  passwords: 0,
  mails: 0,
  documents: 0,
  subscriptions: 0,
  insurances: 0,
  warranties: 0,
  vehicles: 0,
  loans: 0,
  prospects: 0,
  shopping: 0,
  notes: 0,
  useful_sites: 0,
  projects: 0,
  events: 0,
  file_transfers: 0,
  trips: 0,
  video_downloads: 0,
  meetings: 0,
  letters: 0,
  scripts: 0,
})

const fetchCounts = async () => {
  const fetches = [
    { key: 'contacts', resource: 'contacts' },
    { key: 'properties', resource: 'properties' },
    { key: 'companies', resource: 'companies' },
    { key: 'passwords', resource: 'password_entries' },
    { key: 'mails', resource: 'mail_accounts' },
    { key: 'documents', resource: 'documents' },
    { key: 'subscriptions', resource: 'subscriptions' },
    { key: 'insurances', resource: 'insurances' },
    { key: 'warranties', resource: 'warranties' },
    // Vehicules en service : les vendus restent consultables sur la page.
    { key: 'vehicles', resource: 'vehicles', count: (list) => list.filter(v => v.status !== 'vendu').length },
    // Prets en cours seulement : les prets rendus restent dans l'historique de la page.
    { key: 'loans', resource: 'loans', count: (list) => list.filter(l => l.status !== 'returned').length },
    // Articles restant a acheter : ceux deja dans le caddie ne comptent plus.
    { key: 'shopping', resource: 'shopping_items', count: (list) => list.filter(i => !i.checked).length },
    // Prospects a traiter : ni convertis ni ecartes.
    { key: 'prospects', resource: 'prospects', count: (list) => list.filter(p => !['converted', 'discarded'].includes(p.status)).length },
    { key: 'notes', resource: 'notes' },
    // Scripts en cours : ni publies ni abandonnes.
    { key: 'scripts', resource: 'scripts', count: (list) => list.filter(s => !['published', 'abandoned'].includes(s.status)).length },
    { key: 'useful_sites', resource: 'useful_sites' },
    { key: 'projects', resource: 'projects' },
    { key: 'events', resource: 'events' },
    { key: 'file_transfers', resource: 'file_transfers' },
    { key: 'trips', resource: 'trips' },
    { key: 'video_downloads', resource: 'video_downloads' },
    { key: 'meetings', resource: 'meetings' },
    { key: 'letters', resource: 'letters' },
  ]

  const results = await Promise.allSettled(
    fetches.map(f => useCrud(f.resource).list())
  )

  fetches.forEach((f, i) => {
    if (results[i].status === 'fulfilled' && Array.isArray(results[i].value)) {
      counts.value[f.key] = f.count ? f.count(results[i].value) : results[i].value.length
    }
  })
}

// Solde du mois courant, calcule par le serveur avec la meme formule que la page Budget
const monthlyBalance = ref(null)

const fetchBudgetSummary = async () => {
  try {
    const today = new Date()
    const summary = await get('/budget_entries/summary', { params: { year: today.getFullYear() } })
    const current = summary.months?.find(m => m.month === today.getMonth() + 1)
    if (current) monthlyBalance.value = parseFloat(current.balance)
  } catch {
    monthlyBalance.value = null
  }
}

// GET /api/languages renvoie { languages, available_names } et non un tableau
const languages = ref([])

const fetchLanguages = async () => {
  try {
    const data = await get('/languages')
    languages.value = data.languages || []
  } catch {
    languages.value = []
  }
}

const languagesSubtitle = computed(() => {
  const total = languages.value.length
  const practicedToday = languages.value.filter(l => l.practiced_today).length
  const label = `${total} langue${total > 1 ? 's' : ''}`
  return practicedToday > 0 ? `${label} · ${practicedToday} pratiquée${practicedToday > 1 ? 's' : ''} aujourd'hui` : label
})

// Rappels en cours (GET /api/reminders?status=active) ; la pastille de l'icone suit les echus
const activeReminders = ref([])

const fetchReminders = async () => {
  try {
    activeReminders.value = await get('/reminders', { params: { status: 'active' } })
    const now = new Date()
    updateAppBadge(activeReminders.value.filter(r => new Date(r.remind_at) <= now).length)
  } catch {
    activeReminders.value = []
  }
}

const shoppingSubtitle = computed(() => {
  const n = counts.value.shopping
  return n ? `${n} article${n > 1 ? 's' : ''} à acheter` : 'Liste vide'
})

const remindersSubtitle = computed(() => {
  const now = new Date()
  const due = activeReminders.value.filter(r => new Date(r.remind_at) <= now).length
  if (due > 0) return `${due} à traiter`
  const total = activeReminders.value.length
  return `${total} programmé${total > 1 ? 's' : ''}`
})

// Rapports du matin d'Alfred : le plus recent dit s'il reste a lire
const dailyReports = ref([])

const fetchDailyReports = async () => {
  try {
    dailyReports.value = await get('/daily_reports')
  } catch {
    dailyReports.value = []
  }
}

const reportsSubtitle = computed(() => {
  const latest = dailyReports.value[0]
  if (!latest) return 'Le tour d\'horizon de 9 h'
  if (latest.status === 'done' && !latest.read) return `Nouveau : ${latest.human_date.replace(/ \d{4}$/, '')}`
  return `${dailyReports.value.length} rapport${dailyReports.value.length > 1 ? 's' : ''}`
})

const budgetSubtitle = computed(() => {
  if (monthlyBalance.value === null) return 'Solde du mois indisponible'
  const formatted = monthlyBalance.value.toLocaleString('fr-FR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
  return `Solde du mois : ${monthlyBalance.value >= 0 ? '+' : ''}${formatted} €`
})

const formattedDate = computed(() => {
  return new Date().toLocaleDateString('fr-FR', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  })
})

const modules = computed(() => [
  { name: 'Contacts', icon: '👥', subtitle: `${counts.value.contacts} contact${counts.value.contacts > 1 ? 's' : ''}`, to: '/contacts' },
  { name: 'Immobilier', icon: '🏠', subtitle: `${counts.value.properties} bien${counts.value.properties > 1 ? 's' : ''}`, to: '/properties' },
  { name: 'Entreprises', icon: '🏢', subtitle: `${counts.value.companies} entreprise${counts.value.companies > 1 ? 's' : ''}`, to: '/companies' },
  { name: 'Budget', icon: '💰', subtitle: budgetSubtitle.value, to: '/budget' },
  { name: 'Langues', icon: '🌍', subtitle: languagesSubtitle.value, to: '/languages' },
  { name: 'Agenda', icon: '📅', subtitle: `${counts.value.events} événement${counts.value.events > 1 ? 's' : ''}`, to: '/agenda' },
  { name: 'Mots de passe', icon: '🔐', subtitle: `${counts.value.passwords} entree${counts.value.passwords > 1 ? 's' : ''}`, to: '/passwords' },
  { name: 'Messagerie', icon: '📧', subtitle: `${counts.value.mails} compte${counts.value.mails > 1 ? 's' : ''}`, to: '/mails' },
  { name: 'Sante', icon: '🏥', subtitle: 'Infos & documents', to: '/health' },
  { name: 'Abonnements', icon: '🔄', subtitle: `${counts.value.subscriptions} abonnement${counts.value.subscriptions > 1 ? 's' : ''}`, to: '/subscriptions' },
  { name: 'Assurances', icon: '🛡️', subtitle: `${counts.value.insurances} contrat${counts.value.insurances > 1 ? 's' : ''}`, to: '/insurances' },
  { name: 'Vehicules', icon: '🚗', subtitle: `${counts.value.vehicles} véhicule${counts.value.vehicles > 1 ? 's' : ''}`, to: '/vehicles' },
  { name: 'Garanties', icon: '🧾', subtitle: `${counts.value.warranties} garantie${counts.value.warranties > 1 ? 's' : ''}`, to: '/warranties' },
  { name: 'Courses', icon: '🛒', subtitle: shoppingSubtitle.value, to: '/shopping' },
  { name: 'Prets', icon: '🤝', subtitle: `${counts.value.loans} prêt${counts.value.loans > 1 ? 's' : ''} en cours`, to: '/loans' },
  { name: 'Prospects', icon: '🎯', subtitle: `${counts.value.prospects} prospect${counts.value.prospects > 1 ? 's' : ''} à traiter`, to: '/prospects' },
  { name: 'Reunions', icon: '🎙️', subtitle: `${counts.value.meetings} compte${counts.value.meetings > 1 ? 's' : ''} rendu${counts.value.meetings > 1 ? 's' : ''}`, to: '/meetings' },
  { name: 'Rappels', icon: '⏰', subtitle: remindersSubtitle.value, to: '/reminders' },
  { name: 'Textos', icon: '💬', subtitle: 'Alfred par SMS', to: '/sms' },
  { name: 'Notes', icon: '📝', subtitle: `${counts.value.notes} note${counts.value.notes > 1 ? 's' : ''}`, to: '/notes' },
  { name: 'Sites utiles', icon: '🔗', subtitle: `${counts.value.useful_sites} site${counts.value.useful_sites > 1 ? 's' : ''}`, to: '/useful-sites' },
  { name: 'Mes projets', icon: '🚀', subtitle: `${counts.value.projects} projet${counts.value.projects > 1 ? 's' : ''}`, to: '/projects' },
  { name: 'Mon profil', icon: '👤', subtitle: 'Donnees personnelles', to: '/profile' },
  { name: 'CV', icon: '📄', subtitle: 'Experiences, formations, competences', to: '/cv' },
  { name: 'Documents', icon: '📁', subtitle: `${counts.value.documents} document${counts.value.documents > 1 ? 's' : ''}`, to: '/documents' },
  { name: 'Scripts', icon: '✍️', subtitle: `${counts.value.scripts} script${counts.value.scripts > 1 ? 's' : ''} en cours`, to: '/scripts' },
  { name: 'Courrier', icon: '✉️', subtitle: `${counts.value.letters} brouillon${counts.value.letters > 1 ? 's' : ''}`, to: '/letters' },
  { name: 'Transfert', icon: '📤', subtitle: `${counts.value.file_transfers} fichier${counts.value.file_transfers > 1 ? 's' : ''} partage${counts.value.file_transfers > 1 ? 's' : ''}`, to: '/transfer' },
  { name: 'Voyages', icon: '✈️', subtitle: `${counts.value.trips} voyage${counts.value.trips > 1 ? 's' : ''}`, to: '/trips' },
  { name: 'Downloader', icon: '🎬', subtitle: `${counts.value.video_downloads} telechargement${counts.value.video_downloads > 1 ? 's' : ''}`, to: '/downloader' },
  { name: 'Sentinelle', icon: '🛰️', subtitle: 'Veille désinformation et droit du travail', to: '/sentinelle' },
  { name: 'Outils', icon: '🧰', subtitle: 'PDF et images', to: '/tools' },
  { name: 'Rapports', icon: '🗞️', subtitle: reportsSubtitle.value, to: '/reports' },
  { name: 'Alfred', icon: '🎩', subtitle: 'Intendant IA : instructions, outils, mémoire', to: '/alfred' },
])

onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown)
  desktopQuery.removeEventListener('change', onBreakpointChange)
  document.body.style.overflow = ''
})

onMounted(() => {
  window.addEventListener('keydown', onKeydown)
  desktopQuery.addEventListener('change', onBreakpointChange)
  fetchCounts()
  fetchBudgetSummary()
  fetchLanguages()
  fetchReminders()
  fetchDailyReports()
})
</script>
