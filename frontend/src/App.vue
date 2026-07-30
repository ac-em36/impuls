<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue'

type ScoreEntry = {
  id: number
  player_name: string
  points: number
  turns: number
  duration_seconds: number
  inserted_at: string | null
}

const tileCount = 16
const maxMisses = 3
const localScoresKey = 'impuls-scores'
const useBackend = import.meta.env.VITE_USE_BACKEND === 'true'

const tiles = Array.from({ length: tileCount }, (_, index) => index)
const activeTile = ref<number | null>(null)
const points = ref(0)
const turns = ref(0)
const streak = ref(0)
const misses = ref(0)
const preparing = ref(false)
const countdown = ref(3)
const started = ref(false)
const finished = ref(false)
const saving = ref(false)
const playerName = ref('Spieler')
const saveMessage = ref('')
const error = ref('')
const leaderboard = ref<ScoreEntry[]>([])
const targetDeadline = ref(0)
const targetWindowMs = ref(1500)
const now = ref(Date.now())
const startedAt = ref(0)
let ticker: number | undefined
let countdownTicker: number | undefined

const durationSeconds = computed(() => {
  if (startedAt.value === 0) {
    return 0
  }

  return Math.max(1, Math.round((Date.now() - startedAt.value) / 1000))
})

const remainingMs = computed(() => Math.max(0, targetDeadline.value - now.value))
const chargePercent = computed(() => {
  if (!started.value || finished.value) {
    return 0
  }

  return Math.round((remainingMs.value / targetWindowMs.value) * 100)
})

const canSave = computed(() => {
  return finished.value && playerName.value.trim().length >= 2 && !saving.value
})

const level = computed(() => Math.floor(turns.value / 10) + 1)

const paceLabel = computed(() => `${(targetWindowMs.value / 1000).toFixed(2)}s`)

const actionLabel = computed(() => {
  if (preparing.value) {
    return `Los in ${countdown.value}`
  }

  return started.value ? 'Neu starten' : 'Los'
})

async function readJsonResponse(response: Response) {
  const contentType = response.headers.get('content-type') ?? ''

  if (contentType.includes('application/json')) {
    return response.json()
  }

  const body = await response.text()
  const details = body.trim().startsWith('<')
    ? 'Der Server hat HTML statt JSON geliefert. Laeuft Postgres?'
    : body.slice(0, 180)

  throw new Error(`${response.status} ${response.statusText}: ${details}`)
}

function loadLocalScores() {
  const rawScores = window.localStorage.getItem(localScoresKey)

  if (!rawScores) {
    return []
  }

  try {
    return JSON.parse(rawScores) as ScoreEntry[]
  } catch (_err) {
    return []
  }
}

function saveLocalScore(score: ScoreEntry) {
  const scores = [score, ...loadLocalScores()]
    .sort((a, b) => b.points - a.points || a.duration_seconds - b.duration_seconds)
    .slice(0, 10)

  window.localStorage.setItem(localScoresKey, JSON.stringify(scores))
  leaderboard.value = scores
}

async function fetchApi(input: RequestInfo | URL, init?: RequestInit) {
  const controller = new AbortController()
  const timeout = window.setTimeout(() => controller.abort(), 1800)

  try {
    return await fetch(input, {
      ...init,
      signal: controller.signal,
    })
  } finally {
    window.clearTimeout(timeout)
  }
}

function nextTarget() {
  const previous = activeTile.value
  let candidate = Math.floor(Math.random() * tileCount)

  if (previous !== null && tileCount > 1) {
    while (candidate === previous) {
      candidate = Math.floor(Math.random() * tileCount)
    }
  }

  activeTile.value = candidate
  targetWindowMs.value = Math.max(210, Math.round(1320 * Math.pow(0.974, turns.value)))
  targetDeadline.value = Date.now() + targetWindowMs.value
  now.value = Date.now()
}

function startTicker() {
  window.clearInterval(ticker)
  ticker = window.setInterval(() => {
    now.value = Date.now()

    if (!started.value || finished.value || activeTile.value === null) {
      return
    }

    if (now.value >= targetDeadline.value) {
      missSignal()
    }
  }, 80)
}

function resetRound() {
  window.clearInterval(ticker)
  window.clearInterval(countdownTicker)

  points.value = 0
  turns.value = 0
  streak.value = 0
  misses.value = 0
  countdown.value = 3
  activeTile.value = null
  saveMessage.value = ''
  error.value = ''
}

function beginRound() {
  preparing.value = false
  started.value = true
  finished.value = false
  startedAt.value = Date.now()
  nextTarget()
  startTicker()
}

function startGame() {
  resetRound()
  preparing.value = true
  started.value = false
  finished.value = false

  countdownTicker = window.setInterval(() => {
    countdown.value -= 1

    if (countdown.value <= 0) {
      window.clearInterval(countdownTicker)
      beginRound()
    }
  }, 1000)
}

function finishGame() {
  finished.value = true
  started.value = false
  preparing.value = false
  activeTile.value = null
  window.clearInterval(ticker)
  window.clearInterval(countdownTicker)
}

function missSignal() {
  misses.value += 1
  streak.value = 0
  turns.value += 1
  points.value = Math.max(0, points.value - 35)

  if (misses.value >= maxMisses) {
    finishGame()
    return
  }

  nextTarget()
}

function pressTile(tile: number) {
  if (!started.value || finished.value) {
    return
  }

  if (tile !== activeTile.value) {
    missSignal()
    return
  }

  const speedBonus = Math.ceil(remainingMs.value / 20)
  const streakBonus = streak.value * 12
  points.value += 100 + speedBonus + streakBonus
  streak.value += 1
  turns.value += 1

  nextTarget()
}

async function loadLeaderboard() {
  error.value = ''

  if (!useBackend) {
    leaderboard.value = loadLocalScores()
    return
  }

  try {
    const response = await fetchApi('/api/scores')
    const result = await readJsonResponse(response)

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`)
    }

    leaderboard.value = result.data
  } catch (err) {
    leaderboard.value = loadLocalScores()
    error.value =
      err instanceof Error
        ? `${err.message} Lokale Vorschau-Bestenliste aktiv.`
        : 'Bestenliste konnte nicht geladen werden. Lokale Vorschau-Bestenliste aktiv.'
  }
}

async function saveScore() {
  if (!canSave.value) {
    return
  }

  saving.value = true
  error.value = ''
  saveMessage.value = ''

  if (!useBackend) {
    saveLocalScore({
      id: Date.now(),
      player_name: playerName.value.trim(),
      points: points.value,
      turns: Math.max(1, turns.value),
      duration_seconds: durationSeconds.value,
      inserted_at: new Date().toISOString(),
    })

    saveMessage.value = 'Ergebnis im Browser gespeichert.'
    saving.value = false
    return
  }

  try {
    const response = await fetchApi('/api/scores', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        score: {
          player_name: playerName.value.trim(),
          points: points.value,
          turns: Math.max(1, turns.value),
          duration_seconds: durationSeconds.value,
        },
      }),
    })

    const result = await readJsonResponse(response)

    if (!response.ok) {
      throw new Error(result.errors ? JSON.stringify(result.errors) : `HTTP ${response.status}`)
    }

    saveMessage.value = 'Ergebnis gespeichert.'
    await loadLeaderboard()
  } catch (err) {
    saveLocalScore({
      id: Date.now(),
      player_name: playerName.value.trim(),
      points: points.value,
      turns: Math.max(1, turns.value),
      duration_seconds: durationSeconds.value,
      inserted_at: new Date().toISOString(),
    })
    saveMessage.value = 'Ergebnis lokal gespeichert. Postgres/API ist gerade nicht erreichbar.'
    error.value =
      err instanceof Error ? err.message : 'Ergebnis konnte nicht in Postgres gespeichert werden.'
  } finally {
    saving.value = false
  }
}

onMounted(loadLeaderboard)

onUnmounted(() => {
  window.clearInterval(ticker)
  window.clearInterval(countdownTicker)
})
</script>

<template>
  <main
    class="grid h-dvh grid-cols-1 grid-rows-[minmax(0,1fr)_auto] gap-2 overflow-hidden bg-[#090d14] bg-[radial-gradient(circle_at_18%_8%,rgba(20,184,166,0.22),transparent_28rem),radial-gradient(circle_at_88%_90%,rgba(250,204,21,0.12),transparent_24rem)] p-2 text-slate-100 md:grid-cols-[minmax(0,1fr)_20rem] md:grid-rows-1 md:gap-4 md:p-4"
  >
    <section
      class="grid min-h-0 grid-rows-[auto_auto_minmax(0,1fr)_auto] gap-2 overflow-hidden rounded-lg border border-white/10 bg-slate-950/88 p-3 shadow-2xl shadow-black/30 md:p-5"
      aria-labelledby="game-title"
    >
      <div class="flex items-center justify-between gap-3">
        <div>
          <p class="mb-1 text-xs font-black uppercase tracking-[0.16em] text-teal-300">Impuls</p>
          <h1
            id="game-title"
            class="text-base font-black tracking-normal text-slate-300 sm:text-xl"
          >
            Reaktionslauf
          </h1>
        </div>
        <button
          id="start-game"
          class="min-h-10 min-w-28 rounded-md bg-teal-400 px-4 text-sm font-black text-slate-950 transition hover:-translate-y-0.5 hover:bg-yellow-300 disabled:cursor-not-allowed disabled:opacity-50"
          type="button"
          @click="startGame"
        >
          {{ actionLabel }}
        </button>
      </div>

      <div class="h-2 overflow-hidden rounded-full bg-slate-800" aria-label="Signalzeit">
        <span
          class="block h-full rounded-full bg-gradient-to-r from-teal-300 via-yellow-300 to-orange-500 transition-[width] duration-75"
          :style="{ width: `${chargePercent}%` }"
        ></span>
      </div>

      <div
        id="signal-board"
        class="relative grid aspect-square min-h-0 w-[min(100%,calc(100dvh-13rem))] max-w-[62dvh] grid-cols-4 gap-1.5 place-self-center sm:gap-2 md:w-[min(100%,60dvh)]"
        :class="{ preparing }"
        aria-label="Spielfeld"
      >
        <button
          v-for="tile in tiles"
          :id="`tile-${tile}`"
          :key="tile"
          class="grid min-w-0 place-items-center rounded-lg border transition duration-100 hover:-translate-y-0.5"
          :class="
            activeTile === tile
              ? 'scale-[1.02] border-teal-100 bg-[radial-gradient(circle_at_50%_40%,rgba(250,204,21,0.92),transparent_34%),linear-gradient(145deg,#2dd4bf,#f97316)] shadow-[0_0_34px_rgba(45,212,191,0.42)]'
              : 'border-white/10 bg-gradient-to-br from-slate-800 to-slate-950 shadow-inner shadow-black/40'
          "
          type="button"
          @click="pressTile(tile)"
        ></button>
        <div
          v-if="preparing"
          id="countdown-overlay"
          class="absolute inset-0 grid place-items-center rounded-lg bg-slate-950/75 backdrop-blur"
          aria-live="assertive"
        >
          <span class="grid aspect-square w-32 place-items-center rounded-full bg-teal-300 text-7xl font-black leading-none text-slate-950">
            {{ countdown }}
          </span>
        </div>
        <div
          v-if="finished"
          id="finished-overlay"
          class="absolute inset-0 grid place-items-center rounded-lg bg-slate-950/78 p-4 backdrop-blur"
        >
          <div class="grid w-full max-w-md gap-3 rounded-lg border border-white/10 bg-slate-900/95 p-4 shadow-2xl shadow-black/50">
            <div>
              <p class="text-xs font-black uppercase tracking-[0.16em] text-teal-300">Runde beendet</p>
              <p id="finished-message" class="mt-1 text-2xl font-black text-white">
                {{ points }} Punkte
              </p>
              <p class="mt-1 text-sm font-bold text-slate-400">
                {{ turns }} Signale in {{ durationSeconds }} Sekunden
              </p>
            </div>

            <form id="score-form" class="grid gap-2" @submit.prevent="saveScore">
              <label class="text-sm font-black text-slate-300" for="player-name">Name</label>
              <input
                id="player-name"
                v-model="playerName"
                class="min-h-11 min-w-0 rounded-md border border-white/10 bg-slate-950 px-3 text-white outline-none transition placeholder:text-slate-500 focus:border-teal-300 focus:ring-4 focus:ring-teal-300/15"
                type="text"
                minlength="2"
                maxlength="32"
                autocomplete="nickname"
              />
              <div class="grid grid-cols-2 gap-2">
                <button
                  class="min-h-11 rounded-md bg-teal-300 px-4 text-sm font-black text-slate-950 transition hover:-translate-y-0.5 hover:bg-yellow-300 disabled:cursor-not-allowed disabled:opacity-50"
                  type="submit"
                  :disabled="!canSave"
                >
                  {{ saving ? 'Speichern...' : 'Speichern' }}
                </button>
                <button
                  class="min-h-11 rounded-md border border-white/10 bg-white/5 px-4 text-sm font-black text-slate-100 transition hover:-translate-y-0.5 hover:bg-white/10"
                  type="button"
                  @click="startGame"
                >
                  Erneut spielen
                </button>
              </div>
            </form>

            <p v-if="saveMessage" class="rounded-md bg-lime-400/15 px-3 py-2 text-sm font-black text-lime-200">
              {{ saveMessage }}
            </p>
            <p v-if="error" class="rounded-md bg-red-500/15 px-3 py-2 text-sm font-black text-red-200">
              {{ error }}
            </p>
          </div>
        </div>
      </div>

      <div class="grid grid-cols-5 gap-1.5 sm:gap-2" aria-live="polite">
        <div class="min-w-0 rounded-lg bg-white/[0.06] p-2 ring-1 ring-white/10">
          <span class="block text-[0.62rem] font-black uppercase text-slate-500 sm:text-xs">Punkte</span>
          <strong class="block text-base font-black text-white sm:text-xl">{{ points }}</strong>
        </div>
        <div class="min-w-0 rounded-lg bg-white/[0.06] p-2 ring-1 ring-white/10">
          <span class="block text-[0.62rem] font-black uppercase text-slate-500 sm:text-xs">Serie</span>
          <strong class="block text-base font-black text-white sm:text-xl">{{ streak }}</strong>
        </div>
        <div class="min-w-0 rounded-lg bg-white/[0.06] p-2 ring-1 ring-white/10">
          <span class="block text-[0.62rem] font-black uppercase text-slate-500 sm:text-xs">Fehler</span>
          <strong class="block text-base font-black text-white sm:text-xl">{{ misses }}/{{ maxMisses }}</strong>
        </div>
        <div class="min-w-0 rounded-lg bg-white/[0.06] p-2 ring-1 ring-white/10">
          <span class="block text-[0.62rem] font-black uppercase text-slate-500 sm:text-xs">Stufe</span>
          <strong class="block text-base font-black text-white sm:text-xl">{{ level }}</strong>
        </div>
        <div class="min-w-0 rounded-lg bg-white/[0.06] p-2 ring-1 ring-white/10">
          <span class="block text-[0.62rem] font-black uppercase text-slate-500 sm:text-xs">Tempo</span>
          <strong class="block text-base font-black text-white sm:text-xl">{{ paceLabel }}</strong>
        </div>
      </div>
    </section>

    <aside
      class="max-h-full min-h-0 overflow-hidden rounded-lg border border-white/10 bg-slate-950/88 p-4 shadow-2xl shadow-black/30 md:block"
      :class="{ hidden: started || preparing }"
      aria-labelledby="leaderboard-title"
    >
      <p class="mb-1 text-xs font-black uppercase tracking-[0.16em] text-teal-300">Postgres</p>
      <h2 id="leaderboard-title" class="text-2xl font-black tracking-normal text-white">Bestenliste</h2>
      <ol id="leaderboard-list" class="mt-4 grid max-h-[calc(100dvh-9rem)] gap-2 overflow-auto">
        <li
          v-for="entry in leaderboard"
          :key="entry.id"
          class="flex items-center justify-between gap-4 rounded-lg bg-white/[0.06] px-3 py-2 ring-1 ring-white/10"
        >
          <span class="overflow-hidden text-ellipsis whitespace-nowrap text-slate-300">{{ entry.player_name }}</span>
          <strong class="font-black text-teal-300">{{ entry.points }}</strong>
        </li>
      </ol>
      <p v-if="leaderboard.length === 0" class="mt-4 rounded-md bg-white/[0.06] px-3 py-2 font-black text-slate-300">
        Noch keine Ergebnisse gespeichert.
      </p>
    </aside>
  </main>
</template>
