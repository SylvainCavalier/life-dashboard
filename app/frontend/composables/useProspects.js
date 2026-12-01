// Libelles de la page Prospects (modeles Prospect, ProspectList, ProspectSearch).

export const statuses = [
  { value: 'new', label: 'Nouveau', badge: 'bg-gray-100 text-gray-700' },
  { value: 'to_contact', label: 'À contacter', badge: 'bg-amber-100 text-amber-800' },
  { value: 'contacted', label: 'Contacté', badge: 'bg-sky-100 text-sky-800' },
  { value: 'converted', label: 'Dans mes contacts', badge: 'bg-emerald-100 text-emerald-800' },
  { value: 'discarded', label: 'Écarté', badge: 'bg-gray-100 text-gray-400 line-through' },
]

export const statusLabel = (value) => statuses.find(s => s.value === value)?.label || value
export const statusBadge = (value) => statuses.find(s => s.value === value)?.badge || 'bg-gray-100 text-gray-700'

export const emailStatuses = [
  { value: 'verified', label: 'vérifié', badge: 'bg-emerald-50 text-emerald-700' },
  { value: 'guessed', label: 'supposé', badge: 'bg-amber-50 text-amber-700' },
]

export const emailStatusLabel = (value) => emailStatuses.find(s => s.value === value)?.label || ''
export const emailStatusBadge = (value) => emailStatuses.find(s => s.value === value)?.badge || ''

export const sourceLabels = { manual: 'Saisi', registry: 'Registre', web: 'Web' }

export const hostOf = (url) => {
  try {
    return new URL(url).host.replace(/^www\./, '')
  } catch {
    return url
  }
}
