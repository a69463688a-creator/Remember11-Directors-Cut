<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { BookOpen, ChevronLeft, ChevronRight, EyeOff, LockKeyhole, NotebookPen, Undo2, X } from 'lucide-vue-next'
import { days, finale, pad, retryFrom } from './route'
import { advancePhase, previous, restorePhase, routeDiaryKey, tabFor, tabs, type Phase } from './progress'
import { useSave } from './useSave'
import DayJournal from './DayJournal.vue'
import StoryReader from './StoryReader.vue'
import Recovery from './Recovery.vue'
import './cut.css'

const props = defineProps<{ account?: string }>()
defineEmits<{ close: [] }>()
const reader = ref<HTMLElement>()
const phase = ref<Phase>('first')
const unlocked = computed(() => tabFor(phase.value))
const stage = ref(0)
const reading = ref(false)
const storyButton = ref<HTMLButtonElement>()
const day = ref(0)
// Looking back should keep the dates already reached, without exposing later ones.
const latestFirstDay = ref(0)
const step = ref(-1)
const question = ref(0)
const showPosition = ref(false)
const panel = ref<'memo' | 'retry'>()
const result = ref('')
const memo = ref('')
const draft = ref('')
const conclusion = ref('')
const diary = ref<Record<string, string>>({})
const checked = ref<string[]>([])
const cleared = computed(() => phase.value !== 'first')
const confirming = ref<'first' | 'satoru' | 'questions' | 'undo'>()
const key = 'remember11:standalone:v1'
const { saved, save, warning, canImport, importLegacy } = useSave(key)
const storageOK = computed(() => !warning.value)

memo.value = saved.memo ?? ''
draft.value = saved.draft ?? ''
conclusion.value = saved.conclusion ?? ''
diary.value = saved.diary ?? {}
checked.value = saved.checked ?? []
phase.value = restorePhase(saved.phase, checked.value)
if (Number.isInteger(saved.day) && days[saved.day] && (cleared.value || saved.day < 7)) day.value = saved.day
if (!cleared.value) {
  const last = saved.latestFirstDay
  latestFirstDay.value = Number.isInteger(last) && last >= day.value && last < 7 ? last : day.value
}
const calendarDays = computed(() => (cleared.value ? 7 : latestFirstDay.value + 1))
function returnToStart() {
  day.value = 0
  latestFirstDay.value = 0
}
watch(
  checked,
  (marks) => {
    const available = restorePhase(phase.value, marks)
    if (available === phase.value) return
    phase.value = available
    if (!cleared.value) returnToStart()
    switchStage(unlocked.value)
  },
  { deep: true },
)
watch(
  [day, latestFirstDay, memo, checked, phase, draft, conclusion, diary],
  () => {
    save({
      day: day.value,
      latestFirstDay: cleared.value ? undefined : latestFirstDay.value,
      memo: memo.value,
      checked: checked.value,
      phase: phase.value,
      draft: draft.value,
      conclusion: conclusion.value,
      diary: diary.value,
    })
  },
  { deep: true },
)

const current = computed(() => days[day.value])
const chapter = computed(() => (day.value < 7 ? 0 : 1))
function hasDiary(index: number) {
  return (index !== 13 || unlocked.value >= 1) && !!diary.value[routeDiaryKey(index)]?.trim()
}
function conceal() {
  confirming.value = undefined
  step.value = -1
  question.value = 0
  showPosition.value = false
  panel.value = undefined
  result.value = ''
}
function togglePanel(name: 'memo' | 'retry') {
  const wasOpen = panel.value === name
  conceal()
  if (!wasOpen) panel.value = name
}
function chooseQuestion(n: number) {
  conceal()
  question.value = n
}
function switchStage(index: number) {
  if (index < 0 || index > unlocked.value) return
  conceal()
  reading.value = false
  stage.value = index
  nextTick(() => {
    if (reader.value && reader.value.getBoundingClientRect().top < 0) reader.value.scrollIntoView()
  })
}
function toggleStory(open: boolean) {
  if (stage.value !== 4 || unlocked.value < 4) return
  reading.value = open
  nextTick(() => {
    const target = open ? reader.value?.querySelector<HTMLElement>('.r11-story-head') : storyButton.value
    target?.focus({ preventScroll: true })
    target?.scrollIntoView({ block: 'nearest' })
  })
}
function changeDay(index: number) {
  if (index < 0) return
  if (!cleared.value) {
    if (index >= 7 || index > latestFirstDay.value + 1) return
    latestFirstDay.value = Math.max(latestFirstDay.value, index)
  }
  if (index === days.length) return phase.value === 'satoru' ? askToMark() : switchStage(1)
  day.value = index
  switchStage(0)
}
function askToMark() {
  conceal()
  if (phase.value === 'first' || phase.value === 'satoru' || phase.value === 'questions')
    confirming.value = phase.value
}
function advance() {
  const before = phase.value
  if (before === 'first' || before === 'questions') {
    if (confirming.value !== before) return
    const marks = before === 'first' ? ['end1'] : ['end19', 'end20']
    checked.value = [...new Set([...checked.value, ...marks])]
  }
  phase.value = advancePhase(before, checked.value)
  if (before === 'first') day.value = 7
  switchStage(unlocked.value)
}
function undo() {
  phase.value = previous(phase.value)
  if (!cleared.value) {
    checked.value = checked.value.filter((id) => id !== 'end1')
    returnToStart()
  }
  switchStage(unlocked.value)
}
function coverOnLeave() {
  if (document.hidden) conceal()
}
onMounted(() => document.addEventListener('visibilitychange', coverOnLeave))
onBeforeUnmount(() => document.removeEventListener('visibilitychange', coverOnLeave))
</script>

<template>
  <article ref="reader" class="r11" aria-label="Remember11 攻略 · 导演剪辑版">
    <header class="r11-hero">
      <div class="r11-kicker">攻略　 /　导演剪辑版</div>
      <h2>Remember<span>11</span></h2>
      <button v-if="account !== undefined" class="r11-close" aria-label="关闭攻略" @click="$emit('close')">
        <X :size="19" />
      </button>
    </header>
    <nav v-if="unlocked > 0" :class="{ compact: unlocked > 3 }" aria-label="攻略章节">
      <button
        v-for="(item, i) in tabs.slice(0, unlocked + 1)"
        :key="item"
        :aria-pressed="stage === i"
        @click="switchStage(i)"
      >
        <small>{{ pad(i + 1) }}</small
        >{{ item }}
      </button>
    </nav>
    <div class="r11-content">
      <p v-if="warning" class="r11-warning" role="alert">{{ warning }}</p>
      <template v-if="!confirming && stage === 0">
        <div v-if="calendarDays > 1" class="r11-calendar" :class="{ 'r11-history': !cleared }">
          <div
            v-for="(name, c) in cleared ? ['心篇', '悟篇'] : ['1 月']"
            :key="name"
            role="group"
            :aria-label="name"
          >
            <b>{{ name }}</b>
            <button
              v-for="n in calendarDays"
              :key="n"
              :aria-label="cleared ? name + '第' + n + '天' : '1 月 ' + (10 + n) + ' 日'"
              :aria-pressed="day === c * 7 + n - 1"
              :title="hasDiary(c * 7 + n - 1) ? '已写日记' : undefined"
              @click="changeDay(c * 7 + n - 1)"
            >
              {{ 10 + n }}
            </button>
          </div>
        </div>
        <div class="r11-heading">
          <h3>
            <template v-if="cleared">{{ chapter ? '悟' : '心' }}篇　</template>1 月 {{ 11 + (day % 7) }} 日
          </h3>
          <span>DAY {{ pad(1 + (day % 7)) }}</span>
        </div>
        <p class="r11-lead">{{ current.save }}</p>
      </template>
      <DayJournal
        v-if="!confirming"
        :key="phase + ':' + stage + ':' + day"
        v-model="diary"
        :stage="stage"
        :phase="phase"
        :day="day"
        :date-count="cleared ? 14 : calendarDays"
        :storage-ok="storageOK"
        @open="conceal"
      />
      <template v-if="confirming === 'undo'">
        <div class="r11-heading">
          <h3>退回上一步？</h3>
          <Undo2 :size="20" />
        </div>
        <p>
          攻略会重新隐藏这一步的内容，保留你的日记、笔记和收集记录。{{
            phase === 'satoru' ? '结局 01 的通关标记会一并撤销。' : ''
          }}
        </p>
        <div class="r11-flex r11-turn">
          <button class="r11-link" @click="conceal">取消</button>
          <button class="r11-solid" @click="undo">确认退回</button>
        </div>
      </template>
      <template v-else-if="confirming">
        <div class="r11-heading">
          <h3>确认通关进度</h3>
          <LockKeyhole :size="20" />
        </div>
        <p v-if="confirming === 'first'" class="r11-lead">
          请先确认游戏的结局列表里已登记 01，并保存系统数据。如果只达成了其他结局，先返回攻略继续游玩。
        </p>
        <p v-else-if="confirming === 'satoru'" class="r11-lead">
          确认已读完悟篇前六天。进入 1 月 17 日时，请在连续提问之前单独留档。
        </p>
        <p v-else class="r11-lead">
          请确认游戏里已登记结局 19 和 20，尾声也已读完。若只登记了 19，请返回攻略，在「只查从哪里重试」中输入 19。
        </p>
        <div class="r11-flex r11-turn">
          <button class="r11-link" @click="conceal"><ChevronLeft :size="16" />返回攻略</button>
          <button class="r11-solid" @click="advance">
            {{
              confirming === 'first'
                ? '已达成 01，标记推完'
                : confirming === 'satoru'
                  ? '已读完悟篇前六天'
                  : '已达成 19、20，标记推完'
            }}
          </button>
        </div>
      </template>
      <template v-else-if="stage === 0">
        <div v-if="current.steps.length" class="r11-box">
          <button v-if="step < 0" class="r11-row" @click="step = 0">
            <EyeOff :size="17" />卡住了，查看当天提示<ChevronRight :size="17" />
          </button>
          <template v-else>
            <div class="r11-flex">
              <strong>提示 {{ step + 1 }} / {{ current.steps.length }}</strong>
              <button class="r11-link" @click="conceal">收起提示</button>
            </div>
            <p aria-live="polite">{{ current.steps[step] }}</p>
            <div class="r11-flex">
              <button class="r11-link" :disabled="step === 0" @click="step--">上一条</button>
              <button v-if="step + 1 < current.steps.length" class="r11-link" @click="step++">下一条</button>
              <button v-else class="r11-link" @click="conceal">读完，合上</button>
            </div>
          </template>
        </div>
        <div class="r11-flex r11-turn">
          <button class="r11-link" :disabled="day === 0" @click="changeDay(day - 1)">
            <ChevronLeft :size="16" />{{ day === 7 ? '回心篇' : '前一天' }}
          </button>
          <button v-if="!cleared && day === 6" class="r11-solid" @click="askToMark">标记通关</button>
          <button v-else class="r11-solid" @click="changeDay(day + 1)">
            {{ day === 6 ? '进入悟篇' : day === 12 && unlocked ? '进入独立推理' : '下一天'
            }}<ChevronRight :size="16" />
          </button>
        </div>
        <p class="r11-note">
          {{ cleared ? 'K 是心篇存档，S 是悟篇存档，数字对应天数。' : 'K1 代表第 1 天的存档，依此类推。' }}
          每个结局读完都要保存系统数据。没有列出的选择可以自己决定，没出现的对话直接略过。
        </p>
      </template>

      <template v-else-if="stage === 1 && phase === 'reflection'">
        <div class="r11-heading">
          <h3>读完尾声，先停一停</h3>
          <NotebookPen :size="20" />
        </div>
        <p class="r11-lead">
          不翻资料，试着讲一遍你刚读完的故事。哪件事最让你意外？哪两段经历似乎无法同时成立？把还不确定的地方留成问题。
        </p>
        <textarea v-model="memo" aria-label="初步推理" rows="6" placeholder="我的第一版解释……"></textarea>
        <p class="r11-note">可在这里续写推理笔记，也可以用自己的纸笔。后面会出现分支走法，想好再继续。</p>
        <div class="r11-turn r11-flex">
          <button class="r11-link" @click="confirming = 'undo'">返回上一步</button>
          <button class="r11-solid" @click="advance">标记初步推理完成</button>
        </div>
      </template>
      <template v-else-if="stage === 1">
        <div class="r11-heading">
          <h3>悟篇　1 月 17 日</h3>
          <span>DAY 07</span>
        </div>
        <p class="r11-lead">
          连续提问开始前，留一份不覆盖的
          S7。现在可以合上攻略，按自己的推理走到底。无论走到哪里，先把这一遍读完，保存系统数据。
        </p>
        <div class="r11-box">
          <button class="r11-row" :aria-expanded="panel === 'memo'" @click="togglePanel('memo')">
            <NotebookPen :size="17" />我的推理笔记<ChevronRight :size="17" />
          </button>
          <template v-if="panel === 'memo'">
            <p class="r11-note">
              先记下亲眼见过的事，再写自己的解释。哪一段最难解释？如果猜错了，什么证据能推翻它？
            </p>
            <textarea
              v-model="memo"
              rows="5"
              autocomplete="off"
              aria-label="我的推理笔记"
              placeholder="我目前的猜想是……"
            ></textarea>
            <p class="r11-note">{{ storageOK ? '笔记自动保存在本机。清空文字即可删除。' : warning }}</p>
          </template>
        </div>
        <div class="r11-box">
          <button class="r11-row" :aria-expanded="panel === 'retry'" @click="togglePanel('retry')">
            <Undo2 :size="17" />只查从哪里重试，不看选项<ChevronRight :size="17" />
          </button>
          <template v-if="panel === 'retry'">
            <label class="r11-search">
              <input
                v-model="result"
                inputmode="numeric"
                maxlength="2"
                autocomplete="off"
                aria-label="悟篇结局编号"
                placeholder="输入刚刚在悟篇登记的两位结局编号"
              />
            </label>
            <p v-if="result.length === 2" class="r11-note" aria-live="polite">{{ retryFrom(result) }}</p>
          </template>
        </div>
        <div class="r11-box">
          <button v-if="!question" class="r11-row" @click="chooseQuestion(1)">
            <LockKeyhole :size="17" />已经试过，想单独核对一问<ChevronRight :size="17" />
          </button>
          <template v-else>
            <div class="r11-flex">
              <strong>仅查当前一问</strong><button class="r11-link" @click="conceal">合上</button>
            </div>
            <p>
              从第 7 天连续推理的第一问算起，不计尾声。按常见中文 PC
              版从上往下数。这里只给一条可通关的走法，有些问题允许其他选择。
            </p>
            <div class="r11-question">
              <button
                v-for="n in finale.length"
                :key="n"
                :aria-pressed="question === n"
                @click="chooseQuestion(n)"
              >
                第 {{ n }} 问
              </button>
            </div>
            <div class="r11-answer" aria-live="polite">
              <template v-if="showPosition">
                <strong>第 {{ question }} 问 · 选第 {{ finale[question - 1] }} 项</strong>
                <button class="r11-link" @click="showPosition = false">收起序号</button>
              </template>
              <button v-else class="r11-solid" @click="showPosition = true">
                只显示第 {{ question }} 问的序号
              </button>
            </div>
          </template>
        </div>
        <p class="r11-note">尾声提问前留「悟·终」，继续读到最后，保存系统数据。</p>
        <div class="r11-flex r11-turn">
          <button class="r11-link" @click="changeDay(12)"><ChevronLeft :size="16" />回到前一天</button>
          <button v-if="phase === 'questions'" class="r11-solid" @click="askToMark">标记尾声已读完</button>
          <button v-else class="r11-solid" @click="switchStage(2)">回到全结局<ChevronRight :size="16" /></button>
        </div>
      </template>

      <StoryReader v-else-if="stage === 4 && unlocked >= 4 && reading" @close="toggleStory(false)" />
      <template v-else-if="stage === 4 && unlocked >= 4">
        <div class="r11-heading">
          <h3>最终推理</h3>
          <NotebookPen :size="20" />
        </div>
        <p class="r11-lead">
          现在，把最后的线索放回故事里。哪些事实在所有结局中都成立？哪一处细节能推翻你原来的猜想？试着从头到尾讲出一个解释，给仍然无法确定的部分留白。
        </p>
        <div class="r11-box r11-story-gate">
          <button ref="storyButton" class="r11-row" @click="toggleStory(true)">
            <BookOpen :size="17" />打开故事梳理<small>全篇剧透</small><ChevronRight :size="17" />
          </button>
          <p class="r11-note">已读完全部 TIPS。想先独立推理，可以写完下面的笔记再打开。阅读与否不影响收集进度。</p>
        </div>
        <details v-if="memo || draft" class="r11-box r11-notes">
          <summary>对照之前的笔记</summary>
          <template v-if="memo"
            ><h4>尾声之后</h4>
            <p>{{ memo }}</p></template
          >
          <template v-if="draft"
            ><h4>读最后一条之前</h4>
            <p>{{ draft }}</p></template
          >
        </details>
        <textarea
          v-model="conclusion"
          aria-label="我的最终推理"
          rows="7"
          placeholder="我的解释、证据，以及尚未解决的问题……"
        ></textarea>
        <p class="r11-note">
          {{ storageOK ? '笔记自动保存在本机。读完梳理后，可以回来补上新的想法。' : warning }}
        </p>
        <div class="r11-turn r11-flex">
          <button class="r11-link" @click="switchStage(3)">回看 TIPS</button>
          <button v-if="phase === 'deduction'" class="r11-solid" @click="advance">标记最终推理完成</button>
          <button v-else class="r11-solid" @click="switchStage(5)">前往追加收集</button>
        </div>
      </template>
      <Recovery
        v-else
        :key="stage + phase"
        v-model="checked"
        v-model:draft="draft"
        :section="stage"
        :phase="phase"
        @advance="advance"
        @switch="switchStage"
      />
    </div>
    <details v-if="canImport" class="r11-import">
      <summary>导入旧版网页记录</summary>
      <p>旧版网页共用一份存档，可能包含后续进度和日记。仅在确认是自己的记录时导入。原记录会保留。</p>
      <button class="r11-link" @click="importLegacy">确认导入并重新打开</button>
    </details>
    <footer>
      <span>{{ storageOK ? '进度和日记只保存在本机' : '无法写入本机，关闭前请另存日记、笔记和进度' }}</span>
      <button v-if="!cleared && !confirming && day !== 6" class="r11-link" @click="askToMark">标记通关</button>
      <button v-if="!confirming && stage < unlocked" class="r11-link" @click="switchStage(unlocked)">
        继续当前进度
      </button>
      <button
        v-if="!confirming && cleared && stage === unlocked && phase !== 'reflection'"
        class="r11-link"
        @click="confirming = 'undo'"
      >
        退回上一步
      </button>
      <button v-if="stage !== 0 || step >= 0" class="r11-link" @click="switchStage(0)">
        <EyeOff :size="14" />收起并回初见
      </button>
    </footer>
  </article>
</template>
