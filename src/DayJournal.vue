<script setup lang="ts">
import { computed, ref } from 'vue'
import { BookOpen, ChevronRight } from 'lucide-vue-next'
import { routeDiaryKey, visibleDiaryPhases, type Phase } from './progress'

const props = defineProps<{ phase: Phase; stage: number; day: number; dateCount: number; storageOk: boolean }>()
const emit = defineEmits<{ open: [] }>()
const diary = defineModel<Record<string, string>>({ required: true })
const labels: Record<Phase, string> = {
  first: '初见',
  satoru: '初见',
  questions: '独立推理',
  reflection: '尾声之后',
  endings: '全结局',
  base: 'TIPS 001–099',
  extra: 'TIPS 100–109',
  draft: '我的假说',
  last: 'TIPS 110',
  deduction: '最终推理',
  bonus: '追加收集',
}

// The parent remounts the journal whenever the route date, tab or progress changes.
const open = ref(false)
const reviewing = ref(false)
const editing = ref('')
const date = ref(props.stage === 0 ? props.day : props.stage === 1 ? 13 : 0)
const accessible = visibleDiaryPhases(props.phase, props.stage)
const section =
  props.stage === 1 && props.phase !== 'reflection' ? 'questions' : accessible[accessible.length - 1].id
const keyFor = (n: number) => (props.stage === 0 ? routeDiaryKey(n) : section + ':' + n)
const current = computed(() => keyFor(date.value))
const field = computed(() => editing.value || current.value)
const note = computed({
  get: () => diary.value[field.value] ?? '',
  set(text: string) {
    const copy = { ...diary.value }
    if (text) copy[field.value] = text
    else delete copy[field.value]
    diary.value = copy
  },
})
function dateLabel(n: number) {
  const prefix = props.phase === 'first' ? '' : n < 7 ? '心篇 · ' : '悟篇 · '
  return prefix + '1 月 ' + (11 + (n % 7)) + ' 日'
}
const entries = computed(() =>
  accessible.flatMap(({ id }) => {
    const result = []
    for (let n = 0; n < props.dateCount; n++) {
      const key = id + ':' + n
      if (editing.value === key || diary.value[key]?.trim())
        result.push({ key, title: dateLabel(n) + '　' + labels[id] })
    }
    return result
  }),
)
function toggle() {
  open.value = !open.value
  reviewing.value = false
  editing.value = ''
  if (open.value) emit('open')
}
function review(show: boolean) {
  reviewing.value = show
  editing.value = ''
}
</script>

<template>
  <div class="r11-box r11-diary">
    <button class="r11-row" :aria-expanded="open" @click="toggle">
      <BookOpen :size="17" />{{ stage === 0 ? '当天日记' : '日记本' }}
      <small v-if="stage !== 0 && entries.length">{{ entries.length }} 篇</small>
      <small v-else-if="diary[current]?.trim()">已记录</small>
      <ChevronRight :size="17" />
    </button>
    <template v-if="open">
      <div class="r11-flex r11-diary-bar">
        <template v-if="reviewing">
          <strong>我的日记 · {{ entries.length }} 篇</strong>
          <button class="r11-link" @click="review(false)">返回写日记</button>
        </template>
        <template v-else>
          <span v-if="stage === 0">{{ dateLabel(date) }}</span>
          <template v-else>
            <select v-model="date" aria-label="日记日期">
              <option v-for="n in dateCount" :key="n" :value="n - 1">
                {{ dateLabel(n - 1) }}{{ diary[keyFor(n - 1)]?.trim() ? ' · 已记' : '' }}
              </option>
            </select>
            <span>{{ labels[section] }}</span>
          </template>
          <button v-if="entries.length" class="r11-link" @click="review(true)">
            翻阅日记（{{ entries.length }}）
          </button>
        </template>
      </div>
      <div v-if="reviewing" class="r11-diary-list">
        <p v-if="!entries.length">还没有日记。</p>
        <div v-for="entry in entries" :key="entry.key">
          <div class="r11-flex">
            <strong>{{ entry.title }}</strong>
            <button class="r11-link" @click="editing = editing === entry.key ? '' : entry.key">
              {{ editing === entry.key ? '完成' : '编辑' }}
            </button>
          </div>
          <textarea
            v-if="editing === entry.key"
            v-model="note"
            rows="4"
            autocomplete="off"
            aria-label="编辑日记"
          ></textarea>
          <p v-else>{{ diary[entry.key] }}</p>
        </div>
      </div>
      <textarea
        v-else
        :key="current"
        v-model="note"
        rows="5"
        autocomplete="off"
        aria-label="日记内容"
        placeholder="今天发生了什么？记下一句在意的话、一个细节，或一个还没想通的问题。"
      ></textarea>
      <p class="r11-note" role="status">
        {{ storageOk ? '自动保存在本机，清空文字即可删除。' : '本机保存失败，请先复制日记另存。' }}
      </p>
    </template>
  </div>
</template>
