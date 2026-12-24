<script setup lang="ts">
import { computed, ref } from 'vue'
import { ChevronRight, ChevronLeft, Search, NotebookPen, BookOpen } from 'lucide-vue-next'
import { routes } from './endings'
import { pad } from './route'
import { collections, pspIndex, tipHelp, tipNumber } from './collection'
import { endCount, tipChecks, type Phase } from './progress'

const props = defineProps<{ section: number; phase: Phase }>()
defineEmits<{ switch: [index: number]; advance: [] }>()
const checks = defineModel<string[]>({ required: true })
const draft = defineModel<string>('draft', { required: true })
const selected = ref<number>()
const route = computed(() => routes.find((r) => r.ends.includes(selected.value ?? 0)))
const endings = computed(() => endCount(checks.value))
const basicReady = computed(() => tipChecks.every(([id]) => checks.value.includes(id)))
const tab = ref(0)
const query = ref('')
const review = ref(false)
function switchGroup(index: number) {
  tab.value = index
  query.value = ''
}
const limit = computed(() => (props.phase === 'base' ? 99 : 109))
const number = computed(() => {
  const n = tipNumber(query.value)
  return n <= limit.value ? n : 0
})
const bonuses = collections.slice(1)
const bonusKeys = bonuses.flatMap((group) => group.items.map(([, id]) => id))
const count = computed(() => bonusKeys.filter((k) => checks.value.includes(k)).length)
</script>

<template>
  <template v-if="section === 2">
    <div class="r11-heading">
      <h3>结局登记表</h3>
      <span>{{ endings }} / 33</span>
    </div>
    <p>点编号看走法，只勾游戏里已登记的结局。「定位下一处缺项」会把跨篇联动排在一起，把 31 的不同走法留在最后。</p>
    <div class="r11-grid" role="group" aria-label="按结局编号查询">
      <button
        v-for="n in 33"
        :key="n"
        :aria-pressed="selected === n"
        :class="{ done: checks.includes('end' + n) }"
        :aria-label="'结局 ' + pad(n) + (checks.includes('end' + n) ? ' 已登记' : '')"
        @click="selected = selected === n ? undefined : n"
      >
        {{ pad(n) }}
      </button>
    </div>
    <button
      v-if="endings < 33"
      class="r11-link"
      @click="selected = routes.flatMap((r) => r.ends).find((n) => !checks.includes('end' + n))"
    >
      定位下一处缺项<ChevronRight :size="15" />
    </button>
    <div v-if="route" class="r11-box r11-route">
      <div class="r11-flex">
        <strong>{{ route.start }}</strong
        ><button class="r11-link" @click="selected = undefined">合上</button>
      </div>
      <p v-for="line in route.steps" :key="line">{{ line }}</p>
      <div class="r11-stamps">
        <label v-for="n in route.ends" :key="n"
          ><input v-model="checks" type="checkbox" :value="'end' + n" />结局 {{ pad(n) }}</label
        >
      </div>
    </div>
    <p class="r11-note">
      普通存档用来改选项。跨篇时，先把前一个结局读完并存系统档，马上用 New Game 或 Short Cut
      进入另一篇。旧的中途读档会沿用旧状态。快捷入口被划掉时，重读对应的「心·终」或「悟·终」并保存，再重做需要的联动。
    </p>
    <p class="r11-note">
      K / S
      加数字指「初见路线」中该篇当天的日初档。首轮自由选择过、没有留档或分支不符时，先按初见提示从头建立一套基准档。S7
      只供同一状态重试，点 01 可查两篇的衔接。
    </p>
    <div class="r11-flex r11-turn">
      <button class="r11-link" @click="$emit('switch', 1)"><ChevronLeft :size="15" />回到推理</button>
      <button v-if="phase === 'endings'" class="r11-solid" :disabled="endings !== 33" @click="$emit('advance')">
        {{ endings === 33 ? '已核对 31 的差分，标记全结局完成' : '还差 ' + (33 - endings) + ' 个结局' }}
      </button>
      <button v-else class="r11-solid" @click="$emit('switch', 3)">前往全 TIPS<ChevronRight :size="16" /></button>
    </div>
  </template>
  <template v-else-if="section === 3">
    <template v-if="phase === 'base'">
      <div class="r11-heading">
        <h3>TIPS 001–099</h3>
        <span>33 / 33 结局</span>
      </div>
      <p>逐项核对游戏里的 TIPS。遇到缺项，输入编号查回收方法。即使有新条目一起开放，也先读到 099 就停。</p>
    </template>
    <template v-else-if="phase === 'extra'">
      <div class="r11-heading">
        <h3>TIPS 100–109</h3>
        <BookOpen :size="20" />
      </div>
      <p class="r11-lead">
        保存系统数据，重新打开游戏的 TIPS 列表。按顺序读完 100 到 109，读完 109
        就合上列表。留意哪些细节改变了你在尾声时的判断。
      </p>
      <div class="r11-turn"><button class="r11-solid" @click="$emit('advance')">标记 100–109 已读完</button></div>
    </template>
    <template v-else-if="phase === 'draft'">
      <div class="r11-heading">
        <h3>先把故事讲一遍</h3>
        <NotebookPen :size="20" />
      </div>
      <p class="r11-lead">
        暂时不要再翻游戏里的资料。用自己的话串起两篇的经历。你能解释开头和结尾吗？哪条证据最支持你的说法？
      </p>
      <textarea
        v-model="draft"
        rows="6"
        aria-label="我的完整假说"
        placeholder="目前能解释整件事的假说是……"
      ></textarea>
      <p class="r11-note">可以在这里写下假说，也可以用纸笔。先保留这个版本，之后再回来看。</p>
      <div class="r11-turn">
        <button class="r11-solid" @click="$emit('advance')">已有自己的解释，查看最后一条</button>
      </div>
    </template>
    <template v-else>
      <div class="r11-heading">
        <h3>最后一条 · TIPS 110</h3>
        <BookOpen :size="20" />
      </div>
      <p class="r11-lead">{{ tipHelp(110) }}</p>
      <p class="r11-note">先别改动原来的笔记。读完后，想一想哪一个细节让你改变了看法。</p>
      <div class="r11-turn">
        <button v-if="phase === 'last'" class="r11-solid" @click="$emit('advance')">
          已读完 110，标记全 TIPS 完成
        </button>
        <button v-else class="r11-solid" @click="$emit('switch', 4)">回到最终推理</button>
      </div>
    </template>
    <button v-if="phase !== 'base'" class="r11-link r11-turn" :aria-expanded="review" @click="review = !review">
      {{ review ? '收起查缺工具' : '回查已读条目' }}
    </button>
    <template v-if="phase === 'base' || review">
      <div class="r11-groups" role="group" aria-label="查缺工具">
        <button
          v-for="(label, i) in ['TIPS 编号', collections[0].label]"
          :key="label"
          :aria-pressed="tab === i"
          @click="switchGroup(i)"
        >
          {{ label }}
        </button>
      </div>
      <template v-if="tab === 0">
        <label class="r11-search">
          <Search :size="17" />
          <input
            v-model="query"
            type="search"
            autocomplete="off"
            aria-label="查缺少的 TIPS 编号"
            :placeholder="'输入 001–' + pad(limit, 3) + ' 或 PSP 索引如 サ16'"
          />
        </label>
        <div v-if="query.trim()" class="r11-box" aria-live="polite">
          <template v-if="number">
            <strong
              >TIPS {{ pad(number, 3) }}{{ pspIndex[number - 1] ? ' · PSP ' + pspIndex[number - 1] : '' }}</strong
            >
            <p>{{ tipHelp(number, limit) }}</p>
          </template>
          <p v-else>只可查询当前阅读范围内的编号或 PSP 索引。</p>
        </div>
      </template>
      <template v-else>
        <label v-for="[category, id, help] of collections[0].items" :key="id" class="r11-task">
          <input v-model="checks" type="checkbox" :value="id" />
          <span
            ><b>{{ category }}　{{ id }}</b
            >{{ help }}</span
          >
        </label>
      </template>
      <h4>按游戏内的记录确认</h4>
      <label v-for="[id, help] of tipChecks" :key="id" class="r11-task">
        <input v-model="checks" type="checkbox" :value="id" />
        <span
          ><b>TIPS {{ id }}</b
          >{{ help }}</span
        >
      </label>
      <div v-if="phase === 'base'" class="r11-flex r11-turn">
        <button class="r11-link" @click="$emit('switch', 2)"><ChevronLeft :size="15" />回结局登记表</button>
        <button class="r11-solid" :disabled="!basicReady" @click="$emit('advance')">标记 001–099 完成</button>
      </div>
    </template>
  </template>
  <template v-else-if="section === 5">
    <div class="r11-heading">
      <h3>追加收集</h3>
      <span>{{ count }} / {{ bonusKeys.length }}</span>
    </div>
    <p>推理告一段落。现在可以放心补相册、语音和全文差分。勾选只记录进度，解锁以游戏内为准。</p>
    <div class="r11-groups" role="group" aria-label="收集类别">
      <button v-for="({ label }, i) in bonuses" :key="label" :aria-pressed="tab === i" @click="switchGroup(i)">
        {{ label }}
      </button>
    </div>
    <label v-for="[category, id, help] of bonuses[tab].items" :key="id" class="r11-task">
      <input v-model="checks" type="checkbox" :value="id" />
      <span
        ><b>{{ category }}　{{ id }}</b
        >{{ help }}</span
      >
    </label>
    <button class="r11-link" @click="$emit('switch', 4)"><ChevronLeft :size="15" />回到最终推理</button>
    <details class="r11-note">
      <summary>版本与参考资料 · 外链含剧透</summary>
      <p>
        按常见中文 PC 版选项顺序、原版结局编号整理。PSP 可用假名索引查前 99
        项。各版菜单和译名可能不同。随机比赛及全文差分需按本机未读状态补齐。
      </p>
      <a href="https://bangumi.tv/subject/topic/15709" target="_blank" rel="noreferrer">中文路线与跨篇存档 ↗</a>
      <a href="https://galgamewiki.blogspot.com/2018/01/remember11_5.html" target="_blank" rel="noreferrer"
        >选项序号 ↗</a
      >
      <a href="https://adayem.wordpress.com/2018/07/26/tips-guide/" target="_blank" rel="noreferrer"
        >TIPS 索引 ↗</a
      >
      <a href="https://www.reddit.com/r/InfinitySeries/comments/qa20gf/" target="_blank" rel="noreferrer"
        >遗漏场景 ↗</a
      >
      <a href="https://www.boku.ru/remember11/remember11-walkthrough-level2/" target="_blank" rel="noreferrer"
        >相册与分支 ↗</a
      >
      <a href="https://gametoushi.com/remember11_chart/" target="_blank" rel="noreferrer">既读与语音 ↗</a>
    </details>
  </template>
</template>
