export const tabs = ['初见路线', '独立推理', '全结局', '全 TIPS', '最终推理', '追加收集']
export const tipChecks = [
  ['001–096', '逐项确认已登记并读完。留意 005、067、070、073、075、076、088、089 里的关联词。'],
  ['097', '已登记至少 11 个不同结局，确认这一项已亮。'],
  ['098', 'Jukebox 已收齐 35 首，确认这一项已亮。'],
  ['099', '已进入全部 154 个场景标题，确认这一项已亮。'],
] as const

// The saved cursor advances only on confirmation. Checklists can invalidate an
// earlier confirmation, but filling them back in must never skip a reading stop.
const phases = [
  { id: 'first', tab: 0 },
  { id: 'satoru', tab: 0 },
  { id: 'questions', tab: 1 },
  { id: 'reflection', tab: 1 },
  { id: 'endings', tab: 2 },
  { id: 'base', tab: 3 },
  { id: 'extra', tab: 3 },
  { id: 'draft', tab: 3 },
  { id: 'last', tab: 3 },
  { id: 'deduction', tab: 4 },
  { id: 'bonus', tab: 5 },
] as const
export type Phase = (typeof phases)[number]['id']
const index = (phase: Phase) => phases.findIndex((p) => p.id === phase)
export const tabFor = (phase: Phase) => phases[index(phase)].tab
export const previous = (phase: Phase) => phases[Math.max(0, index(phase) - 1)].id

// The final date of the route is read on the questions page.
export function routeDiaryKey(day: number) {
  return (day < 7 ? 'first' : day === 13 ? 'questions' : 'satoru') + ':' + day
}

export function visibleDiaryPhases(phase: Phase, stage: number) {
  return phases.slice(0, index(phase) + 1).filter((p) => p.tab <= stage)
}

export function endCount(checks: string[]) {
  return Array.from({ length: 33 }, (_, i) => 'end' + (i + 1)).filter((id) => checks.includes(id)).length
}

export function restorePhase(saved: unknown, checks: string[]): Phase {
  if (!checks.includes('end1')) return 'first'
  // Older readers only had an explicit confirmation for ending 01.
  const phase = phases.find((p) => p.id === saved)?.id ?? 'satoru'
  if (index(phase) >= index('reflection') && (!checks.includes('end19') || !checks.includes('end20')))
    return 'questions'
  if (index(phase) >= index('base') && endCount(checks) !== 33) return 'endings'
  if (index(phase) >= index('extra') && !tipChecks.every(([id]) => checks.includes(id))) return 'base'
  return phase
}

export function advancePhase(current: Phase, checks: string[]): Phase {
  const next = phases[index(current) + 1]?.id ?? current
  return restorePhase(next, checks)
}
