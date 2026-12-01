<template>
  <form @submit.prevent="submit" class="bg-white rounded-xl shadow-sm p-4 space-y-3">
    <ul v-if="errors.length" class="text-sm text-red-600 list-disc list-inside">
      <li v-for="error in errors" :key="error">{{ error }}</li>
    </ul>
    <div>
      <label class="block text-xs font-medium text-gray-600 mb-1">Nom de la liste *</label>
      <input v-model="form.name" required type="text" class="w-full border rounded-lg px-3 py-2 text-sm" placeholder="DRH de PME en Île-de-France" />
    </div>
    <div>
      <label class="block text-xs font-medium text-gray-600 mb-1">Projet</label>
      <select v-model="form.project_id" class="w-full border rounded-lg px-3 py-2 text-sm">
        <option :value="null">Aucun</option>
        <option v-for="p in projects" :key="p.id" :value="p.id">{{ p.name }}</option>
      </select>
      <p class="text-xs text-gray-400 mt-1">Les prospects ajoutés aux contacts rejoignent les contacts du projet.</p>
    </div>
    <div>
      <label class="block text-xs font-medium text-gray-600 mb-1">Fonctions recherchées</label>
      <input v-model="form.target_roles" type="text" class="w-full border rounded-lg px-3 py-2 text-sm" placeholder="DRH, responsable RH, juriste" />
      <p class="text-xs text-gray-400 mt-1">Cible du bouton « Chercher des prospects », séparées par des virgules.</p>
    </div>
    <div>
      <label class="block text-xs font-medium text-gray-600 mb-1">Description</label>
      <textarea v-model="form.description" rows="2" class="w-full border rounded-lg px-3 py-2 text-sm"></textarea>
    </div>
    <div class="flex justify-end gap-2">
      <button type="button" @click="$emit('cancel')" class="text-sm px-3 py-1.5 text-gray-500 hover:text-gray-700">Annuler</button>
      <button type="submit" :disabled="saving" class="bg-black text-white text-sm px-4 py-1.5 rounded-lg hover:bg-gray-800 disabled:opacity-50">
        {{ initial ? 'Enregistrer' : 'Créer' }}
      </button>
    </div>
  </form>
</template>

<script setup>
import { reactive } from 'vue'

const props = defineProps({
  initial: { type: Object, default: null },
  projects: { type: Array, default: () => [] },
  saving: Boolean,
  errors: { type: Array, default: () => [] },
})
const emit = defineEmits(['submit', 'cancel'])

const form = reactive({
  name: props.initial?.name || '',
  project_id: props.initial?.project_id ?? null,
  target_roles: props.initial?.target_roles || '',
  description: props.initial?.description || '',
})

const submit = () => emit('submit', { ...form })
</script>
