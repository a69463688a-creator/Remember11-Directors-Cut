<script setup lang="ts">
import { ref, computed } from 'vue'

// The physical circles move. Rows follow a fixed coordinate and the minds anchored to it.
const coordinates = [
  { place: '朱仓岳', month: '2011.01.', minds: '心、穗鸟' },
  { place: '青鹭岛', month: '2012.01.', minds: '“我”、犬伏' },
  { place: '穗樽日', month: '2011.07.', minds: 'α、Ω' },
]
const circles = [
  { name: '小屋圈', bodies: '心、穗鸟' },
  { name: 'SPHIA 圈', bodies: '金发青年、犬伏' },
  { name: '矿山圈', bodies: '双胞胎兄妹' },
]
const rounds = [
  {
    day: 11,
    label: '第一次醒来',
    frames: [
      ['20:02', '心在设施里照见男人的脸。此时小屋中，黄泉木正在应付突然失控的“心”。'],
      ['20:35', '“我”在小屋里醒来，发现自己被黄泉木按住。刚刚挣扎的是 α，此刻他却在设施里对着镜子哭。'],
      ['21:08', '两人各自醒来，起初都以为做了一场梦。现在可以解释，为什么两人看见陌生的脸相差了 33 分钟。'],
    ],
  },
  {
    day: 12,
    label: '两份笔记',
    frames: [
      ['19:00', '心在青年身体里看到快钟上的 19:33。“我”经过矿山圈，α 在小屋里摆弄录音机。'],
      ['19:33', '手表刚到 19:33，“我”才接手心的身体。心在胎内，α 接手青年身体。'],
      ['20:06', '三圈复位。心和“我”都回到起初的身体。现在回看第一格，哪两件事被写成了同时发生？'],
    ],
  },
  {
    day: 14,
    label: '地下室',
    frames: [
      ['18:11', '心接手青年的身体，随后在地下室被持刀的榎本压住。此时“我”尚未在小屋醒来。'],
      ['18:44', '“我”在小屋录下给心的留言。同一段时间，α 用青年的身体刺杀了榎本。'],
      ['19:17', '“我”回到设施，发现手里握着刀。上一刻还在录音的人和握刀的身体，直到此时才重新合在一起。'],
    ],
  },
] as const
const round = ref<(typeof rounds)[number]>(rounds[1])
const instant = ref(0)
function chooseRound(value: (typeof rounds)[number]) {
  round.value = value
  instant.value = 0
}
const rows = computed(() => coordinates.map((point, i) => ({ ...point, ...circles[(i + instant.value + 1) % 3] })))
</script>

<template>
  <div class="r11-box r11-clock">
    <div class="r11-flex"><strong>三地对照</strong><span>先选场景，再选时刻</span></div>
    <div class="r11-groups" role="group" aria-label="选择转移场景">
      <button
        v-for="item in rounds"
        :key="item.day"
        :aria-pressed="round.day === item.day"
        @click="chooseRound(item)"
      >
        {{ item.label }}
      </button>
    </div>
    <div class="r11-question" role="group" aria-label="切换转移时刻">
      <button v-for="([time], i) in round.frames" :key="time" :aria-pressed="instant === i" @click="instant = i">
        {{ time }}
      </button>
    </div>
    <div aria-live="polite" aria-atomic="true">
      <table>
        <caption>
          每行按顺序配对。α 是哥哥，Ω 是妹妹。“我”指悟篇的叙述者。
        </caption>
        <thead>
          <tr>
            <th scope="col">所在地</th>
            <th scope="col">此刻的意识</th>
            <th scope="col">所在的身体</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="(row, i) in rows" :key="row.place">
            <th scope="row">
              {{ row.place }}<small>{{ row.month }}{{ round.day + (i === 2 ? 1 : 0) }}</small>
            </th>
            <td>{{ row.minds }}</td>
            <td>
              {{ row.bodies }}<small>{{ row.name }}</small>
            </td>
          </tr>
        </tbody>
      </table>
      <p>{{ round.frames[instant][1] }}</p>
    </div>
  </div>
</template>
