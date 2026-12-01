<template>
  <div class="bg-white rounded-xl shadow-sm p-6">
    <h2 class="text-lg font-semibold mb-4">{{ initial?.id ? `Modifier ${initial.name}` : (form.kind === 'company' ? 'Nouvelle entreprise' : 'Nouvelle personne') }}</h2>

    <ul v-if="errors.length" class="mb-4 text-sm text-red-600 list-disc list-inside">
      <li v-for="error in errors" :key="error">{{ error }}</li>
    </ul>

    <form @submit.prevent="submit" class="space-y-5">
      <div v-if="!initial?.id" class="flex gap-2">
        <button
          v-for="k in kinds"
          :key="k.value"
          type="button"
          @click="form.kind = k.value"
          class="text-sm px-3 py-1.5 rounded-full border transition"
          :class="form.kind === k.value ? 'bg-black text-white border-black' : 'bg-white text-gray-600 border-gray-200 hover:border-gray-400'"
        >
          {{ k.label }}
        </button>
      </div>

      <!-- Recherche au registre des entreprises -->
      <div v-if="form.kind === 'company'" class="bg-gray-50 rounded-lg p-4">
        <label class="block text-sm font-medium text-gray-700 mb-1">Rechercher au registre des entreprises</label>
        <div class="flex gap-2">
          <input
            v-model="lookupQuery"
            type="text"
            class="flex-1 border rounded-lg px-3 py-2 text-sm bg-white"
            placeholder="Nom, SIREN ou SIRET"
            @keydown.enter.prevent="lookup"
          />
          <button type="button" @click="lookup" :disabled="lookingUp || lookupQuery.trim().length < 2" class="text-sm px-4 py-2 rounded-lg border bg-white hover:border-gray-400 disabled:opacity-50">
            {{ lookingUp ? 'Recherche...' : 'Chercher' }}
          </button>
        </div>
        <p v-if="lookupError" class="text-xs text-red-600 mt-2">{{ lookupError }}</p>
        <ul v-if="lookupResults.length" class="mt-3 divide-y border rounded-lg bg-white max-h-72 overflow-y-auto">
          <li v-for="r in lookupResults" :key="r.siren">
            <button type="button" @click="pick(r)" class="w-full text-left px-3 py-2 hover:bg-indigo-50">
              <span class="font-medium text-sm text-gray-900">{{ r.name }}</span>
              <span v-if="!r.active" class="ml-2 text-xs text-red-600">fermée</span>
              <span class="block text-xs text-gray-500">
                {{ [r.activity, r.headcount, r.postal_code && `${r.postal_code} ${r.city}`, `SIREN ${r.siren}`].filter(Boolean).join(' · ') }}
              </span>
              <span v-if="r.leaders.length" class="block text-xs text-gray-400 truncate">
                Dirigeants : {{ r.leaders.slice(0, 3).map(l => l.name).join(', ') }}<template v-if="r.leaders.length > 3">...</template>
              </span>
            </button>
          </li>
        </ul>
        <p v-else-if="lookedUp && !lookingUp" class="text-xs text-gray-400 mt-2">Aucune entreprise trouvée.</p>
        <p v-if="form.commercial_opposition" class="text-xs text-amber-700 mt-2">
          Cette entreprise s'est opposée à l'usage commercial de ses données au répertoire Sirene.
        </p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">{{ form.kind === 'company' ? 'Nom de l’entreprise *' : 'Prénom et nom *' }}</label>
          <input v-model="form.name" required type="text" class="w-full border rounded-lg px-3 py-2 text-sm" />
        </div>
        <div v-if="form.kind === 'company'">
          <label class="block text-sm font-medium text-gray-700 mb-1">Activité</label>
          <input v-model="form.activity" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" />
        </div>
        <template v-else>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Fonction</label>
            <input v-model="form.role" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" placeholder="DRH, gérant..." />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Entreprise de la liste</label>
            <select v-model="form.parent_id" class="w-full border rounded-lg px-3 py-2 text-sm">
              <option :value="null">Aucune</option>
              <option v-for="c in companies" :key="c.id" :value="c.id">{{ c.name }}</option>
            </select>
          </div>
        </template>

        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Email</label>
          <div class="flex gap-2">
            <input v-model="form.email" type="email" class="flex-1 border rounded-lg px-3 py-2 text-sm" />
            <select v-if="form.email" v-model="form.email_status" class="border rounded-lg px-2 py-2 text-sm">
              <option v-for="s in emailStatuses" :key="s.value" :value="s.value">{{ s.label }}</option>
            </select>
          </div>
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Téléphone</label>
          <input v-model="form.phone" type="tel" class="w-full border rounded-lg px-3 py-2 text-sm" />
        </div>
        <div v-if="form.kind === 'company'">
          <label class="block text-sm font-medium text-gray-700 mb-1">Site web</label>
          <input v-model="form.website" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" placeholder="exemple.fr" />
          <p class="text-xs text-gray-400 mt-1">Sert à supposer les emails des personnes trouvées.</p>
        </div>
        <div v-else>
          <label class="block text-sm font-medium text-gray-700 mb-1">Profil LinkedIn</label>
          <input v-model="form.linkedin_url" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" />
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Ville</label>
          <input v-model="form.city" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" />
        </div>
        <template v-if="form.kind === 'company'">
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">SIREN</label>
            <input v-model="form.siren" type="text" inputmode="numeric" class="w-full border rounded-lg px-3 py-2 text-sm" />
          </div>
          <div>
            <label class="block text-sm font-medium text-gray-700 mb-1">Effectif</label>
            <input v-model="form.headcount" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" />
          </div>
        </template>
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Statut</label>
          <select v-model="form.status" class="w-full border rounded-lg px-3 py-2 text-sm">
            <option v-for="s in statuses" :key="s.value" :value="s.value">{{ s.label }}</option>
          </select>
        </div>
      </div>

      <div>
        <label class="block text-sm font-medium text-gray-700 mb-1">Notes</label>
        <textarea v-model="form.notes" rows="3" class="w-full border rounded-lg px-3 py-2 text-sm"></textarea>
      </div>

      <div class="flex justify-end gap-3">
        <button type="button" @click="$emit('cancel')" class="text-sm px-4 py-2 text-gray-500 hover:text-gray-700">Annuler</button>
        <button type="submit" :disabled="saving" class="bg-black text-white text-sm px-5 py-2 rounded-lg hover:bg-gray-800 disabled:opacity-50">
          {{ saving ? 'Enregistrement...' : 'Enregistrer' }}
        </button>
      </div>
    </form>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import apiClient from '../../plugins/axios'
import { statuses, emailStatuses } from '../../composables/useProspects'

const props = defineProps({
  initial: { type: Object, default: null },
  companies: { type: Array, default: () => [] },
  saving: Boolean,
  errors: { type: Array, default: () => [] },
})
const emit = defineEmits(['submit', 'cancel'])

const kinds = [
  { value: 'company', label: 'Entreprise' },
  { value: 'person', label: 'Personne' },
]

const FIELDS = [
  'kind', 'parent_id', 'name', 'activity', 'role', 'email', 'email_status', 'phone', 'website', 'linkedin_url',
  'address', 'city', 'siren', 'siret', 'naf_code', 'headcount', 'commercial_opposition', 'source_url', 'status', 'notes',
]
const blank = { kind: 'company', parent_id: null, status: 'new', email_status: 'verified', commercial_opposition: false }
const form = reactive(Object.fromEntries(FIELDS.map(f => [f, props.initial?.[f] ?? blank[f] ?? ''])))
if (!form.email_status) form.email_status = 'verified'

const lookupQuery = ref(props.initial?.name || '')
const lookupResults = ref([])
const lookingUp = ref(false)
const lookedUp = ref(false)
const lookupError = ref('')

const lookup = async () => {
  lookingUp.value = true
  lookupError.value = ''
  try {
    lookupResults.value = (await apiClient.get('/prospects/lookup', { params: { q: lookupQuery.value } })).data || []
    lookedUp.value = true
  } catch (e) {
    lookupError.value = e.response?.data?.errors?.[0] || 'Registre injoignable'
  } finally {
    lookingUp.value = false
  }
}

// La fiche du registre remplit les champs ; ce qui a deja ete saisi a la main est garde.
const pick = (r) => {
  form.name = r.name
  form.siren = r.siren
  form.siret = r.siret || ''
  form.naf_code = r.naf_code || ''
  form.activity = form.activity || r.activity || ''
  form.headcount = r.headcount || ''
  form.address = r.address || ''
  form.city = r.city || form.city
  form.commercial_opposition = r.commercial_opposition
  form.source_url = r.url
  lookupResults.value = []
  lookedUp.value = false
}

const submit = () => {
  const attributes = { ...form }
  if (attributes.kind === 'company') attributes.parent_id = null
  if (!attributes.email) attributes.email_status = null
  emit('submit', attributes)
}
</script>
