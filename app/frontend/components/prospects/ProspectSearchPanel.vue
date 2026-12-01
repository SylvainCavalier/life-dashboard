<template>
  <div class="fixed inset-0 z-50 flex items-start justify-center bg-black/40 p-4 overflow-y-auto" role="dialog" aria-modal="true" @click.self="close">
    <div class="bg-white rounded-xl shadow-xl w-full max-w-3xl my-8">
      <div class="flex items-start justify-between p-5 border-b">
        <div>
          <h2 class="text-lg font-semibold text-gray-900">Prospects chez {{ company.name }}</h2>
          <p class="text-xs text-gray-500">Dirigeants du registre, puis recherche web des fonctions visées. Rien n'est ajouté avant votre choix.</p>
        </div>
        <button @click="close" class="text-gray-400 hover:text-gray-600 text-xl leading-none">&times;</button>
      </div>

      <div class="p-5">
        <!-- Lancement -->
        <form v-if="!search || search.status === 'failed'" @submit.prevent="start" class="space-y-3">
          <p v-if="search?.status === 'failed'" class="text-sm text-red-600">Échec : {{ search.error }}</p>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Fonctions recherchées</label>
            <input v-model="roles" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" placeholder="DRH, responsable RH, dirigeant" />
            <p class="text-xs text-gray-400 mt-1">Trois au plus sont cherchées sur le web. Vide : décideurs en général.</p>
          </div>
          <p v-if="!company.siren" class="text-xs text-amber-700">Sans SIREN, les dirigeants du registre ne sont pas consultés : identifiez l'entreprise au registre depuis sa fiche.</p>
          <p v-if="errors.length" class="text-sm text-red-600">{{ errors.join(' ') }}</p>
          <div class="flex justify-end">
            <button type="submit" :disabled="busy" class="bg-black text-white text-sm px-5 py-2 rounded-lg hover:bg-gray-800 disabled:opacity-50">Lancer la recherche</button>
          </div>
        </form>

        <!-- En cours -->
        <div v-else-if="search.in_progress" class="py-10 text-center text-gray-500 text-sm">
          <div class="inline-block w-6 h-6 border-2 border-gray-300 border-t-black rounded-full animate-spin mb-3"></div>
          <p>Recherche en cours (registre, web, lecture des pages)... environ 30 secondes.</p>
        </div>

        <div v-else-if="search.status !== 'done'" class="py-10 text-center text-gray-500 text-sm">
          <p>La recherche semble interrompue.</p>
          <button @click="discard" class="mt-3 text-sm underline">Recommencer</button>
        </div>

        <!-- Resultats -->
        <div v-else>
          <ul v-if="search.warnings.length" class="mb-4 text-xs text-amber-800 bg-amber-50 rounded-lg p-3 space-y-1">
            <li v-for="w in search.warnings" :key="w">{{ w }}</li>
          </ul>
          <p class="text-xs text-gray-400 mb-3">
            {{ search.stats.registry || 0 }} au registre · {{ search.stats.web_people || 0 }} sur le web ({{ search.stats.web_sources || 0 }} pages lues<template v-if="search.stats.rejected">, {{ search.stats.rejected }} écartée{{ search.stats.rejected > 1 ? 's' : '' }} faute de preuve dans la source</template>)
          </p>

          <p v-if="!candidates.length" class="py-8 text-center text-gray-400 text-sm">Personne de nouveau trouvé.</p>

          <ul class="divide-y border rounded-lg">
            <li v-for="c in candidates" :key="c.name" class="p-3 flex gap-3" :class="{ 'bg-indigo-50/40': c.selected }">
              <input v-model="c.selected" type="checkbox" class="mt-1" />
              <div class="flex-1 min-w-0 space-y-1">
                <div class="flex flex-wrap items-center gap-2">
                  <span class="font-medium text-gray-900">{{ c.name }}</span>
                  <span class="text-sm text-gray-600">{{ c.role }}</span>
                  <span v-if="c.matches_target" class="text-xs px-2 py-0.5 rounded-full bg-indigo-100 text-indigo-700">fonction visée</span>
                  <span class="text-xs px-2 py-0.5 rounded-full bg-gray-100 text-gray-600">{{ sourceLabels[c.source] }}</span>
                  <span v-if="c.existing_contact_id" class="text-xs px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-700">déjà dans les contacts</span>
                </div>
                <div class="flex flex-wrap items-center gap-2">
                  <input v-model="c.email" type="email" placeholder="email" class="border rounded px-2 py-1 text-xs w-64" @input="c.email_status = c.email ? c.email_status || 'verified' : null" />
                  <span v-if="c.email" :class="emailStatusBadge(c.email_status)" class="text-xs px-2 py-0.5 rounded-full">{{ emailStatusLabel(c.email_status) }}</span>
                  <span v-if="c.phone" class="text-xs text-gray-500">{{ c.phone }}</span>
                  <a v-if="c.linkedin_url" :href="c.linkedin_url" target="_blank" rel="noopener" class="text-xs text-indigo-600 hover:underline">LinkedIn</a>
                </div>
                <p v-if="c.evidence" class="text-xs text-gray-500 italic line-clamp-2">« {{ c.evidence }} »</p>
                <a v-if="c.source_url" :href="c.source_url" target="_blank" rel="noopener" class="text-xs text-gray-400 hover:underline">{{ c.source_title || hostOf(c.source_url) }} · {{ hostOf(c.source_url) }}</a>
              </div>
            </li>
          </ul>

          <p v-if="errors.length" class="text-sm text-red-600 mt-3">{{ errors.join(' ') }}</p>
          <div class="flex flex-wrap justify-between gap-3 mt-4">
            <button @click="discard" class="text-sm text-gray-500 hover:text-gray-700">Abandonner et relancer</button>
            <button @click="confirm" :disabled="busy || !selectedCount" class="bg-black text-white text-sm px-5 py-2 rounded-lg hover:bg-gray-800 disabled:opacity-50">
              Ajouter {{ selectedCount }} personne{{ selectedCount > 1 ? 's' : '' }} à la liste
            </button>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onBeforeUnmount } from 'vue'
import apiClient from '../../plugins/axios'
import { sourceLabels, emailStatusLabel, emailStatusBadge, hostOf } from '../../composables/useProspects'

const props = defineProps({
  company: { type: Object, required: true },
  targetRoles: { type: String, default: '' },
})
const emit = defineEmits(['close', 'added'])

const search = ref(null)
const candidates = ref([])
const roles = ref(props.targetRoles || '')
const busy = ref(false)
const errors = ref([])
let timer = null

const selectedCount = computed(() => candidates.value.filter(c => c.selected).length)

const apply = (data) => {
  search.value = data
  if (data.status === 'done' && !candidates.value.length) {
    candidates.value = (data.candidates || []).map(c => ({ ...c, selected: !!c.matches_target && !c.existing_contact_id }))
  }
  if (data.in_progress) schedule()
}

const schedule = () => {
  clearTimeout(timer)
  timer = setTimeout(poll, 2000)
}

const poll = async () => {
  try {
    apply((await apiClient.get(`/prospect_searches/${search.value.id}`)).data)
  } catch {
    schedule()
  }
}

const start = async () => {
  busy.value = true
  errors.value = []
  candidates.value = []
  try {
    apply((await apiClient.post('/prospect_searches', { prospect_id: props.company.id, roles: roles.value })).data)
  } catch (e) {
    errors.value = e.response?.data?.errors || ['Lancement impossible']
  } finally {
    busy.value = false
  }
}

const discard = async () => {
  if (search.value?.id) await apiClient.delete(`/prospect_searches/${search.value.id}`).catch(() => {})
  clearTimeout(timer)
  search.value = null
  candidates.value = []
}

const confirm = async () => {
  busy.value = true
  errors.value = []
  try {
    const selected = candidates.value.filter(c => c.selected).map(c => ({
      name: c.name, role: c.role, email: c.email || null, email_status: c.email ? c.email_status : null,
      phone: c.phone, linkedin_url: c.linkedin_url, source: c.source, source_url: c.source_url,
      notes: c.evidence ? `« ${c.evidence} »` : null,
    }))
    await apiClient.post(`/prospect_searches/${search.value.id}/confirm`, { candidates: selected })
    emit('added')
    emit('close')
  } catch (e) {
    errors.value = e.response?.data?.errors || ['Ajout impossible']
  } finally {
    busy.value = false
  }
}

const close = () => emit('close')

// Une recherche deja lancee (ou terminee, en attente de relecture) est reprise.
onMounted(async () => {
  if (props.company.search?.id) {
    try {
      apply((await apiClient.get(`/prospect_searches/${props.company.search.id}`)).data)
    } catch {
      search.value = null
    }
  }
})

onBeforeUnmount(() => clearTimeout(timer))
</script>
