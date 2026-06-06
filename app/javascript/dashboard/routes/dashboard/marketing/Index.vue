<script setup>
import { ref, computed } from 'vue';
import QuotesTable from './QuotesTable.vue';

defineOptions({ name: 'MarketingIndex' });

const PIPELINE = [
  { key: 'new_lead',  label: 'New Lead',  bg: '#3b82f6', hover: '#2563eb' },
  { key: 'contacted', label: 'Contacted', bg: '#f59e0b', hover: '#d97706' },
  { key: 'qualified', label: 'Qualified', bg: '#8b5cf6', hover: '#7c3aed' },
  { key: 'proposal',  label: 'Proposal',  bg: '#f97316', hover: '#ea580c' },
  { key: 'closing',   label: 'Closing',   bg: '#ec4899', hover: '#db2777' },
  { key: 'won',       label: 'Won',       bg: '#22c55e', hover: '#16a34a' },
];

const allQuotes = ref([]);
const loading = ref(false);
const selectedStage = ref(null);

const selectedStageData = computed(() =>
  PIPELINE.find(s => s.key === selectedStage.value)
);

const selectedQuotes = computed(() =>
  allQuotes.value.filter(q => q.status === selectedStage.value)
);

function columnQuotes(key) {
  return allQuotes.value.filter(q => q.status === key);
}

function totalPremium(quotes) {
  const t = quotes.reduce((s, q) => s + (Number(q.premium_total) || 0), 0);
  return `$${t.toLocaleString(undefined, { minimumFractionDigits: 0 })}`;
}

function conversionRate(index) {
  if (index === 0) return '100%';
  const prev = columnQuotes(PIPELINE[index - 1].key).length;
  const curr = columnQuotes(PIPELINE[index].key).length;
  if (prev === 0) return '0%';
  return `${Math.round((curr / prev) * 100)}%`;
}

function selectStage(key) {
  selectedStage.value = selectedStage.value === key ? null : key;
}

async function fetchQuotes() {
  loading.value = true;
  try {
    const accountId = window.location.pathname.match(/accounts\/(\d+)/)?.[1];
    const { data } = await axios.get(`/api/v1/accounts/${accountId}/quotes`);
    allQuotes.value = Array.isArray(data) ? data : [];
  } catch {
    allQuotes.value = [];
  } finally {
    loading.value = false;
  }
}

fetchQuotes();
</script>

<template>
  <div class="flex flex-col h-full overflow-hidden">
    <!-- Header -->
    <div class="px-6 py-4 border-b border-n-weak flex-shrink-0">
      <h1 class="text-xl font-semibold text-n-slate-12">Pipeline</h1>
      <p class="text-xs text-n-slate-10 mt-0.5">Click a phase to view its quotes</p>
    </div>

    <div v-if="loading" class="flex items-center justify-center flex-1 text-n-slate-10">
      Loading...
    </div>

    <div v-else class="flex flex-1 overflow-hidden">

      <!-- LEFT: Lifecycle chart -->
      <div
        class="transition-all duration-400 ease-in-out flex-shrink-0 overflow-y-auto"
        :class="selectedStage ? 'w-52 border-r border-n-weak' : 'flex-1'"
      >

        <!-- ── EXPANDED: Chevron lifecycle chart ── -->
        <div v-if="!selectedStage" class="p-8 flex flex-col items-center">

          <!-- Chevron flow -->
          <div class="flex w-full overflow-x-auto pb-2" style="gap: 0;">
            <button
              v-for="(stage, i) in PIPELINE"
              :key="stage.key"
              class="relative flex-1 min-w-[120px] flex flex-col items-center justify-center py-5 px-3 text-white cursor-pointer transition-opacity duration-200 hover:opacity-90 active:opacity-80 focus:outline-none select-none"
              :style="{
                background: stage.bg,
                clipPath: i === 0
                  ? 'polygon(0 0, calc(100% - 18px) 0, 100% 50%, calc(100% - 18px) 100%, 0 100%)'
                  : i === PIPELINE.length - 1
                    ? 'polygon(0 0, 100% 0, 100% 100%, 0 100%, 18px 50%)'
                    : 'polygon(0 0, calc(100% - 18px) 0, 100% 50%, calc(100% - 18px) 100%, 0 100%, 18px 50%)',
                marginLeft: i === 0 ? '0' : '-14px',
                zIndex: PIPELINE.length - i,
              }"
              @click="selectStage(stage.key)"
            >
              <span class="text-sm font-bold text-center leading-tight">{{ stage.label }}</span>
              <span class="text-xl font-extrabold mt-1">{{ columnQuotes(stage.key).length }}</span>
              <span class="text-xs opacity-75">{{ totalPremium(columnQuotes(stage.key)) }}</span>
            </button>
          </div>

          <!-- Conversion rate flow -->
          <div class="flex w-full mt-2 overflow-x-auto" style="gap: 0;">
            <div
              v-for="(stage, idx) in PIPELINE"
              :key="stage.key + '_rate'"
              class="flex-1 min-w-[120px] flex flex-col items-center pt-3"
              :style="{ marginLeft: idx === 0 ? '0' : '-14px' }"
            >
              <div class="text-xs text-n-slate-10 font-medium">
                {{ idx === 0 ? 'Start' : `↓ ${conversionRate(idx)}` }}
              </div>
            </div>
          </div>

          <!-- Progress bar showing funnel drop-off -->
          <div class="w-full mt-8 max-w-3xl">
            <div class="flex items-end gap-1.5 h-24 justify-center">
              <div
                v-for="stage in PIPELINE"
                :key="stage.key + '_bar'"
                class="flex-1 rounded-t-md transition-all duration-500 cursor-pointer hover:opacity-80"
                :style="{
                  background: stage.bg,
                  height: allQuotes.length
                    ? `${Math.max(8, (columnQuotes(stage.key).length / allQuotes.length) * 100)}%`
                    : '8%',
                }"
                :title="stage.label + ': ' + columnQuotes(stage.key).length"
                @click="selectStage(stage.key)"
              />
            </div>
            <div class="flex gap-1.5 mt-1">
              <div
                v-for="stage in PIPELINE"
                :key="stage.key + '_label'"
                class="flex-1 text-center text-xs text-n-slate-10 truncate"
              >
                {{ stage.label }}
              </div>
            </div>
          </div>

          <!-- Summary stats -->
          <div class="w-full max-w-3xl mt-8 grid grid-cols-3 gap-4">
            <div class="rounded-xl border border-n-weak p-4 text-center">
              <div class="text-2xl font-bold text-n-slate-12">{{ allQuotes.length }}</div>
              <div class="text-xs text-n-slate-10 mt-1">Total Quotes</div>
            </div>
            <div class="rounded-xl border border-n-weak p-4 text-center">
              <div class="text-2xl font-bold" style="color: #22c55e">{{ columnQuotes('won').length }}</div>
              <div class="text-xs text-n-slate-10 mt-1">Won</div>
            </div>
            <div class="rounded-xl border border-n-weak p-4 text-center">
              <div class="text-2xl font-bold text-n-slate-12">{{ totalPremium(columnQuotes('won')) }}</div>
              <div class="text-xs text-n-slate-10 mt-1">Revenue Won</div>
            </div>
          </div>
        </div>

        <!-- ── COLLAPSED: Vertical mini pipeline ── -->
        <div v-else class="py-4">
          <p class="text-xs text-n-slate-10 px-4 mb-2 uppercase tracking-wide font-semibold">Phases</p>
          <button
            v-for="(stage, i) in PIPELINE"
            :key="stage.key"
            class="w-full flex items-center gap-3 px-4 py-2.5 transition-colors text-left"
            :class="selectedStage === stage.key ? 'bg-n-alpha-2' : 'hover:bg-n-alpha-1'"
            @click="selectStage(stage.key)"
          >
            <div
              class="w-6 h-6 rounded-full flex items-center justify-center text-white text-xs font-bold flex-shrink-0"
              :style="{ background: stage.bg }"
            >
              {{ i + 1 }}
            </div>
            <div class="flex-1 min-w-0">
              <div class="text-sm font-medium text-n-slate-12 truncate">{{ stage.label }}</div>
              <div class="text-xs text-n-slate-10">{{ columnQuotes(stage.key).length }} quotes</div>
            </div>
            <div
              v-if="selectedStage === stage.key"
              class="w-1.5 h-4 rounded-full flex-shrink-0"
              :style="{ background: stage.bg }"
            />
          </button>
        </div>
      </div>

      <!-- RIGHT: Quotes table for selected stage -->
      <div v-if="selectedStage" class="flex-1 flex flex-col overflow-hidden">
        <!-- Stage header -->
        <div
          class="px-6 py-4 border-b border-n-weak flex items-center gap-3 flex-shrink-0"
          :style="{ borderLeftColor: selectedStageData?.bg, borderLeftWidth: '4px' }"
        >
          <button
            class="text-n-slate-10 hover:text-n-slate-12 transition-colors p-1 rounded-lg hover:bg-n-alpha-2"
            title="Back to pipeline"
            @click="selectedStage = null"
          >
            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7" />
            </svg>
          </button>
          <div
            class="w-9 h-9 rounded-full flex items-center justify-center text-white font-bold flex-shrink-0"
            :style="{ background: selectedStageData?.bg }"
          >
            {{ PIPELINE.findIndex(s => s.key === selectedStage) + 1 }}
          </div>
          <div>
            <div class="font-semibold text-n-slate-12 text-base">{{ selectedStageData?.label }}</div>
            <div class="text-xs text-n-slate-10">
              {{ selectedQuotes.length }} quotes · {{ totalPremium(selectedQuotes) }}
            </div>
          </div>
        </div>
        <!-- Table -->
        <div class="flex-1 overflow-auto p-6">
          <QuotesTable
            :quotes="selectedQuotes"
            :empty-message="`No quotes in ${selectedStageData?.label} stage.`"
            :show-contact-button="selectedStage === 'new_lead'"
          />
        </div>
      </div>

    </div>
  </div>
</template>
