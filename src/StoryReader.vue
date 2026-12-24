<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import { ChevronLeft, ChevronRight, List, Search, X } from 'lucide-vue-next'
import { chapters, sources } from './story'
import { pad } from './route'
import TransferClock from './TransferClock.vue'

defineEmits<{ close: [] }>()
const top = ref<HTMLElement>()
const selected = ref(-1)
const chapter = computed(() => chapters[selected.value])
const query = ref('')
function normalize(s: string) {
  return s
    .normalize('NFKC')
    .toLowerCase()
    .replace(/[\s·“”「」]/g, '')
    .replace(/鼷本/g, '榎本')
    .replace(/沙耶香/g, '沙也香')
    .replace(/tip(?=\d)/g, 'tips')
}
const index = chapters.map((part, i) => ({
  i,
  part,
  words: normalize([part.title, part.topic, part.lead, ...part.sections.flat()].join(' ')),
}))
const results = computed(() => {
  const key = normalize(query.value)
  return index.filter(({ words }) => words.includes(key))
})
async function read(i: number) {
  selected.value = i
  await nextTick()
  top.value?.focus({ preventScroll: true })
  top.value?.scrollIntoView({ block: 'start' })
}
</script>

<template>
  <section class="r11-story" aria-label="故事梳理">
    <div ref="top" class="r11-flex r11-story-head" tabindex="-1">
      <button v-if="chapter" class="r11-link" @click="read(-1)"><List :size="16" />梳理目录</button>
      <h3 v-else>故事梳理</h3>
      <button class="r11-link" @click="$emit('close')"><X :size="16" />合上梳理</button>
    </div>
    <template v-if="!chapter">
      <p class="r11-lead">从一场救援讲到尾声的最后一问。可以从头连读，也可以只查你在意的疑点。</p>
      <label class="r11-search">
        <Search :size="17" />
        <input
          v-model="query"
          type="search"
          autocomplete="off"
          placeholder="搜人物、场景或 TIPS 编号"
          aria-label="搜索故事梳理"
        />
      </label>
      <p class="r11-note">
        前十一节参考《Remember11》中文专题站的年表、设定集与解析。最后一节是玩家假说。每节末尾都附有资料链接，方便核对线索。
      </p>
      <div class="r11-story-index">
        <button v-for="{ i, part } in results" :key="i" @click="read(i)">
          <b>{{ pad(i + 1) }}</b>
          <span
            >{{ part.title }}<small>{{ part.topic }}</small></span
          >
          <ChevronRight :size="16" />
        </button>
      </div>
      <p v-if="!results.length">没有找到相关章节。可以试试人名、结局编号或场景名。</p>
      <button v-if="query" class="r11-link" @click="query = ''">清除搜索</button>
    </template>
    <template v-else>
      <div class="r11-story-page">
        <div class="r11-story-number">{{ pad(selected + 1) }} / {{ chapters.length }}　{{ chapter.topic }}</div>
        <h3>{{ chapter.title }}</h3>
        <p class="r11-lead">{{ chapter.lead }}</p>
        <TransferClock v-if="chapter.clock" />
        <section v-for="[kind, heading, ...paragraphs] in chapter.sections" :key="heading">
          <h4>
            <span :class="{ uncertain: kind === '存疑' || kind === '假说' }">{{ kind }}</span
            >{{ heading }}
          </h4>
          <p v-for="paragraph in paragraphs" :key="paragraph">{{ paragraph }}</p>
        </section>
        <aside>
          <strong>对照阅读 · Remember11 中文专题站</strong>
          <div>
            <a
              v-for="id in chapter.refs"
              :key="id"
              :href="'https://remember11.com/' + sources[id][1] + '.html'"
              target="_blank"
              rel="noreferrer"
              >{{ sources[id][0] }} ↗</a
            >
          </div>
        </aside>
      </div>
      <div class="r11-flex r11-turn">
        <button v-if="selected" class="r11-link" @click="read(selected - 1)">
          <ChevronLeft :size="15" />上一节
        </button>
        <button class="r11-link" @click="read(-1)">目录</button>
        <button v-if="selected < chapters.length - 1" class="r11-solid" @click="read(selected + 1)">
          下一节<ChevronRight :size="15" />
        </button>
        <button v-else class="r11-solid" @click="$emit('close')">回到推理笔记</button>
      </div>
    </template>
  </section>
</template>
