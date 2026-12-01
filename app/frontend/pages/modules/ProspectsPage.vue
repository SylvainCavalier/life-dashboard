<template>
  <div class="min-h-screen bg-gray-50 p-6">
    <div class="max-w-7xl mx-auto">
      <router-link to="/" class="text-sm text-gray-400 hover:text-gray-600 mb-4 inline-block">&larr; Retour au dashboard</router-link>

      <div class="flex items-center justify-between mb-6">
        <h1 class="text-2xl font-bold text-gray-900">Prospects</h1>
        <button @click="openListForm()" class="bg-black text-white text-sm px-4 py-2 rounded-lg hover:bg-gray-800 transition">+ Nouvelle liste</button>
      </div>

      <div class="flex flex-col md:flex-row gap-6">
        <!-- Listes -->
        <aside class="md:w-64 flex-shrink-0 space-y-2">
          <ProspectListForm
            v-if="listFormOpen"
            :key="editingList?.id || 'new'"
            :initial="editingList"
            :projects="projects"
            :saving="saving"
            :errors="listErrors"
            @submit="saveList"
            @cancel="listFormOpen = false"
          />
          <p v-if="loaded && !lists.length && !listFormOpen" class="text-sm text-gray-400">Aucune liste. Créez-en une pour commencer.</p>
          <button
            v-for="list in lists"
            :key="list.id"
            @click="selectList(list.id)"
            class="w-full text-left px-3 py-2 rounded-lg transition"
            :class="list.id === currentListId ? 'bg-black text-white' : 'bg-white hover:bg-gray-100 text-gray-700 shadow-sm'"
          >
            <span class="block font-medium text-sm truncate">{{ list.name }}</span>
            <span class="block text-xs opacity-70">
              {{ list.companies_count }} entreprise{{ list.companies_count > 1 ? 's' : '' }} · {{ list.people_count }} personne{{ list.people_count > 1 ? 's' : '' }}
              <template v-if="list.project"> · {{ list.project.name }}</template>
            </span>
          </button>
        </aside>

        <!-- Liste ouverte -->
        <main v-if="currentList" class="flex-1 min-w-0">
          <div class="bg-white rounded-xl shadow-sm p-5 mb-4">
            <div class="flex flex-wrap items-start justify-between gap-3">
              <div class="min-w-0">
                <h2 class="text-xl font-semibold text-gray-900">{{ currentList.name }}</h2>
                <p class="text-sm text-gray-500">
                  <router-link v-if="currentList.project" :to="`/projects/${currentList.project.id}`" class="text-indigo-600 hover:underline">{{ currentList.project.name }}</router-link>
                  <template v-if="currentList.project && currentList.target_roles"> · </template>
                  <span v-if="currentList.target_roles">Cible : {{ currentList.target_roles }}</span>
                </p>
                <p v-if="currentList.description" class="text-sm text-gray-600 mt-1 whitespace-pre-line">{{ currentList.description }}</p>
              </div>
              <div class="flex gap-3 text-sm">
                <button @click="openListForm(currentList)" class="text-gray-500 hover:text-indigo-600">Modifier</button>
                <button @click="deleteList(currentList)" class="text-red-400 hover:text-red-600">Supprimer</button>
              </div>
            </div>
          </div>

          <ProspectForm
            v-if="formOpen"
            :key="editing?.id || `new-${editing?.kind}`"
            class="mb-4"
            :initial="editing"
            :companies="companies"
            :saving="saving"
            :errors="formErrors"
            @submit="saveProspect"
            @cancel="closeForm"
          />

          <div class="flex flex-wrap items-center gap-2 mb-3">
            <button @click="openForm({ kind: 'company' })" class="text-sm px-3 py-1.5 rounded-lg border bg-white hover:border-gray-400">+ Entreprise</button>
            <button @click="openForm({ kind: 'person' })" class="text-sm px-3 py-1.5 rounded-lg border bg-white hover:border-gray-400">+ Personne</button>
            <input v-model="query" type="text" placeholder="Rechercher..." class="border rounded-lg px-3 py-1.5 text-sm flex-1 min-w-[160px]" />
            <select v-model="filterStatus" class="border rounded-lg px-3 py-1.5 text-sm">
              <option value="">Tous les statuts</option>
              <option v-for="s in statuses" :key="s.value" :value="s.value">{{ s.label }}</option>
            </select>
          </div>

          <!-- Selection pour les contacts -->
          <div v-if="selected.length" class="sticky top-2 z-10 flex flex-wrap items-center justify-between gap-3 bg-indigo-600 text-white rounded-lg px-4 py-2 mb-3 shadow">
            <span class="text-sm">{{ selected.length }} sélectionné{{ selected.length > 1 ? 's' : '' }}</span>
            <div class="flex gap-3">
              <button @click="selected = []" class="text-sm opacity-80 hover:opacity-100">Désélectionner</button>
              <button @click="convertSelected" :disabled="converting" class="text-sm bg-white text-indigo-700 font-medium px-3 py-1 rounded disabled:opacity-50">
                {{ converting ? 'Ajout...' : 'Ajouter aux contacts et au CRM' }}
              </button>
            </div>
          </div>
          <p v-if="notice" class="text-sm text-emerald-700 bg-emerald-50 rounded-lg px-3 py-2 mb-3">{{ notice }}</p>
          <p v-if="actionError" class="text-sm text-red-600 bg-red-50 rounded-lg px-3 py-2 mb-3">{{ actionError }}</p>

          <p v-if="prospectsLoaded && !prospects.length" class="text-center text-gray-400 py-12">
            Liste vide : ajoutez une entreprise (recherche au registre) ou une personne.
          </p>

          <div class="space-y-3">
            <div v-for="company in visibleCompanies" :key="company.id" class="bg-white rounded-xl shadow-sm">
              <div class="p-4 flex gap-3" :class="{ 'opacity-50': company.status === 'discarded' }">
                <input type="checkbox" :value="company.id" v-model="selected" :disabled="!!company.contact_id" class="mt-1.5" title="Ajouter l'entreprise elle-même aux contacts" />
                <div class="flex-1 min-w-0">
                  <div class="flex flex-wrap items-center gap-2">
                    <h3 class="font-semibold text-gray-900">{{ company.name }}</h3>
                    <select :value="company.status" @change="updateStatus(company, $event.target.value)" :class="statusBadge(company.status)" class="text-xs rounded-full px-2 py-0.5 border-0 cursor-pointer">
                      <option v-for="s in statuses" :key="s.value" :value="s.value">{{ s.label }}</option>
                    </select>
                    <span v-if="company.commercial_opposition" class="text-xs px-2 py-0.5 rounded-full bg-amber-100 text-amber-800" title="Opposition à l'usage commercial des données au répertoire Sirene">opposition Sirene</span>
                  </div>
                  <p class="text-sm text-gray-500">{{ [company.activity, company.headcount, company.city].filter(Boolean).join(' · ') }}</p>
                  <div class="flex flex-wrap gap-x-4 gap-y-1 text-xs text-gray-500 mt-1">
                    <span v-if="company.siren">SIREN {{ company.siren }}</span>
                    <a v-if="company.website" :href="company.website" target="_blank" rel="noopener" class="text-indigo-600 hover:underline">{{ hostOf(company.website) }}</a>
                    <span v-if="company.email">{{ company.email }} <span :class="emailStatusBadge(company.email_status)" class="px-1.5 rounded-full">{{ emailStatusLabel(company.email_status) }}</span></span>
                    <span v-if="company.phone">{{ company.phone }}</span>
                  </div>
                  <p v-if="company.notes" class="text-xs text-gray-600 mt-1 whitespace-pre-line line-clamp-2">{{ company.notes }}</p>
                </div>
                <div class="flex flex-col items-end gap-2 flex-shrink-0">
                  <button @click="searching = company" class="text-sm px-3 py-1.5 rounded-lg bg-indigo-50 text-indigo-700 hover:bg-indigo-100 whitespace-nowrap">
                    <template v-if="company.search?.in_progress">Recherche en cours...</template>
                    <template v-else-if="company.search?.status === 'done'">{{ company.search.candidates_count }} résultat{{ company.search.candidates_count > 1 ? 's' : '' }} à relire</template>
                    <template v-else>Chercher des prospects</template>
                  </button>
                  <div class="flex gap-3 text-xs">
                    <button @click="openForm({ kind: 'person', parent_id: company.id })" class="text-gray-500 hover:text-indigo-600">+ personne</button>
                    <button @click="openForm(company)" class="text-gray-500 hover:text-indigo-600">Modifier</button>
                    <button @click="deleteProspect(company)" class="text-red-400 hover:text-red-600">Supprimer</button>
                  </div>
                </div>
              </div>
              <ul v-if="peopleOf(company.id).length" class="border-t divide-y">
                <PersonRow v-for="person in peopleOf(company.id)" :key="person.id" :person="person" />
              </ul>
            </div>

            <div v-if="loosePeople.length" class="bg-white rounded-xl shadow-sm">
              <p class="px-4 pt-3 text-xs font-medium text-gray-400 uppercase tracking-wide">Personnes sans entreprise dans la liste</p>
              <ul class="divide-y">
                <PersonRow v-for="person in loosePeople" :key="person.id" :person="person" />
              </ul>
            </div>
          </div>
        </main>
      </div>
    </div>

    <ProspectSearchPanel
      v-if="searching"
      :company="searching"
      :target-roles="currentList?.target_roles || ''"
      @added="refresh"
      @close="searching = null; fetchProspects()"
    />
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch, h } from 'vue'
import { useRoute, useRouter, RouterLink } from 'vue-router'
import apiClient from '../../plugins/axios'
import { statuses, statusBadge, emailStatusLabel, emailStatusBadge, hostOf } from '../../composables/useProspects'
import ProspectForm from '../../components/prospects/ProspectForm.vue'
import ProspectListForm from '../../components/prospects/ProspectListForm.vue'
import ProspectSearchPanel from '../../components/prospects/ProspectSearchPanel.vue'

const route = useRoute()
const router = useRouter()

const lists = ref([])
const projects = ref([])
const prospects = ref([])
const loaded = ref(false)
const prospectsLoaded = ref(false)
const saving = ref(false)
const listFormOpen = ref(false)
const editingList = ref(null)
const listErrors = ref([])
const formOpen = ref(false)
const editing = ref(null)
const formErrors = ref([])
const query = ref('')
const filterStatus = ref('')
const selected = ref([])
const converting = ref(false)
const notice = ref('')
const actionError = ref('')
const searching = ref(null)

const currentListId = computed(() => Number(route.query.list) || lists.value[0]?.id || null)
const currentList = computed(() => lists.value.find(l => l.id === currentListId.value) || null)
const companies = computed(() => prospects.value.filter(p => p.kind === 'company'))

const matches = (p) => {
  if (filterStatus.value && p.status !== filterStatus.value) return false
  const q = query.value.trim().toLowerCase()
  if (!q) return true
  return [p.name, p.activity, p.role, p.email, p.city, p.notes].some(v => v && v.toLowerCase().includes(q))
}

const peopleOf = (companyId) => prospects.value.filter(p => p.parent_id === companyId && matches(p))
// Une entreprise reste visible si l'une de ses personnes correspond au filtre.
const visibleCompanies = computed(() => companies.value.filter(c => matches(c) || peopleOf(c.id).length))
const loosePeople = computed(() => prospects.value.filter(p => p.kind === 'person' && !p.parent_id && matches(p)))

const PersonRow = (props) => {
  const p = props.person
  return h('li', { class: ['px-4 py-2.5 flex gap-3 items-start', p.status === 'discarded' ? 'opacity-50' : ''] }, [
    h('input', {
      type: 'checkbox', class: 'mt-1', disabled: !!p.contact_id, checked: selected.value.includes(p.id),
      onChange: (e) => { selected.value = e.target.checked ? [...selected.value, p.id] : selected.value.filter(id => id !== p.id) },
    }),
    h('div', { class: 'flex-1 min-w-0' }, [
      h('div', { class: 'flex flex-wrap items-center gap-2' }, [
        h('span', { class: 'font-medium text-sm text-gray-900' }, p.name),
        p.role && h('span', { class: 'text-sm text-gray-500' }, p.role),
        h('select', {
          value: p.status, class: ['text-xs rounded-full px-2 py-0.5 border-0 cursor-pointer', statusBadge(p.status)],
          onChange: (e) => updateStatus(p, e.target.value),
        }, statuses.map(s => h('option', { value: s.value, selected: s.value === p.status }, s.label))),
        p.contact && h(RouterLink, { to: '/crm', class: 'text-xs text-emerald-700 hover:underline' }, () => 'fiche CRM'),
      ]),
      h('div', { class: 'flex flex-wrap gap-x-4 gap-y-1 text-xs text-gray-500 mt-0.5' }, [
        p.email && h('span', [p.email, ' ', h('span', { class: ['px-1.5 rounded-full', emailStatusBadge(p.email_status)] }, emailStatusLabel(p.email_status))]),
        p.phone && h('span', p.phone),
        p.linkedin_url && h('a', { href: p.linkedin_url, target: '_blank', rel: 'noopener', class: 'text-indigo-600 hover:underline' }, 'LinkedIn'),
        p.source_url && h('a', { href: p.source_url, target: '_blank', rel: 'noopener', class: 'text-gray-400 hover:underline' }, `source : ${hostOf(p.source_url)}`),
      ]),
      p.notes && h('p', { class: 'text-xs text-gray-500 mt-0.5 line-clamp-2 whitespace-pre-line' }, p.notes),
    ]),
    h('div', { class: 'flex gap-3 text-xs flex-shrink-0' }, [
      h('button', { class: 'text-gray-500 hover:text-indigo-600', onClick: () => openForm(p) }, 'Modifier'),
      h('button', { class: 'text-red-400 hover:text-red-600', onClick: () => deleteProspect(p) }, 'Supprimer'),
    ]),
  ])
}
PersonRow.props = ['person']

const fetchLists = async () => {
  lists.value = (await apiClient.get('/prospect_lists')).data || []
  loaded.value = true
}

const fetchProspects = async () => {
  if (!currentListId.value) {
    prospects.value = []
    return
  }
  prospects.value = (await apiClient.get('/prospects', { params: { prospect_list_id: currentListId.value } })).data || []
  prospectsLoaded.value = true
}

const refresh = () => Promise.all([fetchLists(), fetchProspects()])

const selectList = (id) => router.replace({ query: { list: id } })

watch(currentListId, () => {
  selected.value = []
  notice.value = ''
  actionError.value = ''
  closeForm()
  fetchProspects()
})

const openListForm = (list = null) => {
  editingList.value = list
  listErrors.value = []
  listFormOpen.value = true
}

const saveList = async (attributes) => {
  saving.value = true
  listErrors.value = []
  try {
    if (editingList.value) {
      await apiClient.patch(`/prospect_lists/${editingList.value.id}`, { prospect_list: attributes })
      await fetchLists()
    } else {
      const created = (await apiClient.post('/prospect_lists', { prospect_list: attributes })).data
      await fetchLists()
      selectList(created.id)
    }
    listFormOpen.value = false
  } catch (e) {
    listErrors.value = e.response?.data?.errors || ['Enregistrement impossible']
  } finally {
    saving.value = false
  }
}

const deleteList = async (list) => {
  if (!confirm(`Supprimer la liste « ${list.name} » et ses prospects ? Les contacts déjà créés sont gardés.`)) return
  await apiClient.delete(`/prospect_lists/${list.id}`)
  await fetchLists()
  router.replace({ query: {} })
}

const openForm = (prospect) => {
  editing.value = prospect
  formErrors.value = []
  formOpen.value = true
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

const closeForm = () => {
  formOpen.value = false
  editing.value = null
}

const saveProspect = async (attributes) => {
  saving.value = true
  formErrors.value = []
  try {
    if (editing.value?.id) {
      await apiClient.patch(`/prospects/${editing.value.id}`, { prospect: attributes })
    } else {
      await apiClient.post('/prospects', { prospect: { ...attributes, prospect_list_id: currentListId.value } })
    }
    closeForm()
    await refresh()
  } catch (e) {
    formErrors.value = e.response?.data?.errors || ['Enregistrement impossible']
  } finally {
    saving.value = false
  }
}

const updateStatus = async (prospect, status) => {
  await apiClient.patch(`/prospects/${prospect.id}`, { prospect: { status } })
  await fetchProspects()
}

const deleteProspect = async (prospect) => {
  const extra = prospect.kind === 'company' && peopleOf(prospect.id).length ? ' Ses personnes restent dans la liste, sans entreprise.' : ''
  if (!confirm(`Supprimer « ${prospect.name} » ?${extra}`)) return
  await apiClient.delete(`/prospects/${prospect.id}`)
  selected.value = selected.value.filter(id => id !== prospect.id)
  await refresh()
}

const convertSelected = async () => {
  converting.value = true
  notice.value = ''
  actionError.value = ''
  try {
    const results = (await apiClient.post('/prospects/convert', { ids: selected.value })).data.results
    const created = results.filter(r => r.created).length
    const linked = results.length - created
    notice.value = [
      created && `${created} contact${created > 1 ? 's' : ''} créé${created > 1 ? 's' : ''} avec sa fiche CRM`,
      linked && `${linked} déjà dans vos contacts, rattaché${linked > 1 ? 's' : ''}`,
    ].filter(Boolean).join(' · ') + (currentList.value?.project ? ` (contacts du projet ${currentList.value.project.name})` : '')
    selected.value = []
    await fetchProspects()
  } catch (e) {
    actionError.value = e.response?.data?.errors?.join(' ') || 'Ajout impossible'
  } finally {
    converting.value = false
  }
}

onMounted(async () => {
  const [, projectsResponse] = await Promise.all([fetchLists(), apiClient.get('/projects').catch(() => ({ data: [] }))])
  projects.value = projectsResponse.data || []
  await fetchProspects()
})
</script>
