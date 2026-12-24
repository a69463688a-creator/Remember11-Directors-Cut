import { computed, onBeforeUnmount, onMounted, ref } from 'vue'

// Older readers may lack the diary and some note fields. Reject unreadable
// records before a new selection can overwrite them with a blank save.
function parseSave(raw: string) {
  const data = JSON.parse(raw)
  if (
    !data ||
    typeof data !== 'object' ||
    Array.isArray(data) ||
    !['day', 'phase', 'checked', 'memo', 'draft', 'conclusion', 'diary'].some((k) => k in data) ||
    ('day' in data && !Number.isInteger(data.day)) ||
    ['phase', 'memo', 'draft', 'conclusion'].some((k) => k in data && typeof data[k] !== 'string') ||
    ('checked' in data &&
      (!Array.isArray(data.checked) || data.checked.some((v: unknown) => typeof v !== 'string'))) ||
    ('diary' in data &&
      (!data.diary ||
        typeof data.diary !== 'object' ||
        Array.isArray(data.diary) ||
        Object.values(data.diary).some((v) => typeof v !== 'string')))
  )
    throw new Error('Invalid progress record')
  return data
}

export function useSave(baseKey: string) {
  // Some browsers use one storage area for all file URLs. Native copies and
  // signed-in site readers already have isolated profiles or account keys.
  const key = location.protocol === 'file:' ? baseKey + ':' + location.href.split(/[?#]/)[0] : baseKey
  let expected: string | null = null
  let blocked = false
  const warning = ref('')
  const hasLegacy = ref(false)
  const canImport = computed(() => hasLegacy.value && !warning.value)

  function stop(message: string) {
    blocked = true
    warning.value = message
  }
  function load() {
    try {
      expected = localStorage.getItem(key)
      if (expected !== null) return parseSave(expected)
      if (key !== baseKey) hasLegacy.value = localStorage.getItem(baseKey) !== null
    } catch {
      stop('无法读取本机存档，已暂停保存以保护原记录。请先复制新写的内容，再检查浏览器存储。')
    }
    return {}
  }

  function checkCurrent() {
    if (blocked) return false
    if (localStorage.getItem(key) === expected) return true
    stop('本机存档已在别处更改。本页已暂停保存，请先复制新写的内容，再重新打开攻略。')
    return false
  }
  function save(data: object) {
    try {
      if (!checkCurrent()) return false
      const raw = JSON.stringify(data)
      localStorage.setItem(key, raw)
      expected = raw
      hasLegacy.value = false
      warning.value = ''
      return true
    } catch {
      warning.value = '本机保存失败，请先复制新写的内容，再检查存储权限和剩余空间。'
      return false
    }
  }

  function importLegacy() {
    if (!canImport.value || expected !== null) return
    try {
      const old = localStorage.getItem(baseKey)
      if (old !== null && save(parseSave(old))) location.reload()
    } catch {
      hasLegacy.value = false
      warning.value = '无法导入旧版记录。原记录已保留，可以从头开始。'
    }
  }

  function onStorage(event: StorageEvent) {
    if (event.key !== null && event.key !== key) return
    try {
      checkCurrent()
    } catch {
      stop('本机存储不可用。请先复制新写的内容，再重新打开攻略。')
    }
  }
  onMounted(() => window.addEventListener('storage', onStorage))
  onBeforeUnmount(() => window.removeEventListener('storage', onStorage))
  return { saved: load(), save, warning, canImport, importLegacy }
}
