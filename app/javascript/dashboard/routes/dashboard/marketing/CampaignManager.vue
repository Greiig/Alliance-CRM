<script setup>
import { ref, computed, reactive } from 'vue';

defineOptions({ name: 'CampaignManager' });

const view = ref('list');   // 'list' | 'create' | 'detail'
const step = ref(1);        // wizard step: 1=filters 2=select 3=details
const campaigns = ref([]);
const searchResults = ref([]);
const selectedClients = ref(new Set());
const focusedCampaign = ref(null);
const loadingList = ref(false);
const searching = ref(false);
const saving = ref(false);
const searchError = ref('');

const filters = reactive({
  policy_type: '', expiry_from: '', expiry_to: '',
  min_premium: '', max_premium: '', client_name: '',
  phone_number: '', days_to_expiry: '', business_type: '',
});

const form = reactive({
  name: '', campaign_type: 'renewal', status: 'active',
  description: '', start_date: '', end_date: '', budget: '',
});

const accountId = computed(() => window.location.pathname.match(/accounts\/(\d+)/)?.[1]);
const apiBase   = computed(() => `/api/v1/accounts/${accountId.value}/insurance_campaigns`);

const selectedArr = computed(() =>
  searchResults.value.filter(r => selectedClients.value.has(r.PolicyNumber))
);
const allSelected = computed(() =>
  searchResults.value.length > 0 && selectedClients.value.size === searchResults.value.length
);

const TYPE_COLOR = {
  renewal: 'bg-blue-100 text-blue-800', winback: 'bg-purple-100 text-purple-800',
  upsell: 'bg-amber-100 text-amber-800', acquisition: 'bg-teal-100 text-teal-800',
};
const CAM_STATUS = {
  active: 'bg-green-100 text-green-800', completed: 'bg-slate-100 text-slate-700',
  draft: 'bg-yellow-100 text-yellow-800',
};
const CLI_STATUS = {
  pending: 'bg-slate-100 text-slate-600', contacted: 'bg-blue-100 text-blue-800',
  converted: 'bg-green-100 text-green-800', not_interested: 'bg-red-100 text-red-800',
};
const POL_STATUS = {
  'Active': 'bg-green-100 text-green-800',
  'Expiring Soon': 'bg-amber-100 text-amber-800',
  'Expired': 'bg-red-100 text-red-800',
};

function fmtDate(d) { return d ? new Date(d).toLocaleDateString('en-GB') : '—'; }
function fmtCur(v)  { return v != null ? `$${Number(v).toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 })}` : '—'; }
function label(s)   { return s?.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()) || ''; }

async function fetchCampaigns() {
  loadingList.value = true;
  try {
    const { data } = await axios.get(apiBase.value);
    campaigns.value = Array.isArray(data) ? data : [];
  } catch { campaigns.value = []; }
  finally { loadingList.value = false; }
}

async function doSearch() {
  searching.value = true;
  searchError.value = '';
  searchResults.value = [];
  selectedClients.value = new Set();
  try {
    const params = Object.fromEntries(Object.entries(filters).filter(([, v]) => v !== ''));
    const { data } = await axios.get(`${apiBase.value}/search`, { params });
    searchResults.value = data.data || [];

    step.value = 2;
  } catch {
    searchError.value = 'Search failed. Verify the insurance database configuration.';
  } finally { searching.value = false; }
}

function toggleClient(pn) {
  const s = new Set(selectedClients.value);
  s.has(pn) ? s.delete(pn) : s.add(pn);
  selectedClients.value = s;
}

function toggleAll() {
  selectedClients.value = allSelected.value
    ? new Set()
    : new Set(searchResults.value.map(r => r.PolicyNumber));
}

async function saveNewCampaign() {
  if (!form.name.trim()) return;
  saving.value = true;
  try {
    await axios.post(apiBase.value, {
      campaign:        { ...form },
      search_criteria: { ...filters },
      clients:         selectedArr.value,
    });
    resetCreate();
    view.value = 'list';
    await fetchCampaigns();
  } finally { saving.value = false; }
}

async function openCampaign(id) {
  loadingList.value = true;
  try {
    const { data } = await axios.get(`${apiBase.value}/${id}`);
    focusedCampaign.value = data;
    view.value = 'detail';
  } finally { loadingList.value = false; }
}

async function setClientStatus(clientId, newStatus) {
  try {
    await axios.patch(`${apiBase.value}/${focusedCampaign.value.id}/update_client`, {
      client_id: clientId,
      status: newStatus,
    });
    const cl = focusedCampaign.value.clients.find(c => c.id === clientId);
    if (cl) cl.status = newStatus;
  } catch {}
}

async function removeCampaign(id) {
  if (!confirm('Delete this campaign and all its client records?')) return;
  try {
    await axios.delete(`${apiBase.value}/${id}`);
    campaigns.value = campaigns.value.filter(c => c.id !== id);
  } catch {}
}

function exportCsv(rows, filename) {
  if (!rows?.length) return;
  const hdr = ['Client Name','Policy Number','Policy Type','Expiry Date','Premium','Contact','Business Type','Status'];
  const lines = [hdr.join(','), ...rows.map(r => [
    `"${r.client_name || r.ClientName || ''}"`,
    r.policy_number || r.PolicyNumber || '',
    r.policy_type   || r.PolicyType   || '',
    r.expiry_date   || r.ExpiryDate   || '',
    r.premium       || r.Premium      || '',
    r.contact_number|| r.ContactNumber|| '',
    r.business_type || r.BusinessType || '',
    r.status        || r.Status       || '',
  ].join(','))].join('\n');
  const a = Object.assign(document.createElement('a'), {
    href: URL.createObjectURL(new Blob([lines], { type: 'text/csv' })),
    download: `${(filename || 'export').replace(/\s+/g,'_')}_${Date.now()}.csv`,
  });
  a.click();
  URL.revokeObjectURL(a.href);
}

function resetCreate() {
  step.value = 1;
  searchResults.value = [];
  selectedClients.value = new Set();

  searchError.value = '';
  Object.assign(filters, { policy_type:'', expiry_from:'', expiry_to:'', min_premium:'', max_premium:'', client_name:'', phone_number:'', days_to_expiry:'', business_type:'' });
  Object.assign(form,    { name:'', campaign_type:'renewal', status:'active', description:'', start_date:'', end_date:'', budget:'' });
}

function goBack() {
  if (view.value === 'create') { view.value = 'list'; resetCreate(); }
  else if (view.value === 'detail') { view.value = 'list'; focusedCampaign.value = null; }
}

fetchCampaigns();
</script>

<template>
  <div class="flex flex-col h-full overflow-hidden bg-n-surface-1">

    <!-- Header -->
    <div class="px-6 py-4 border-b border-n-weak flex items-center justify-between flex-shrink-0">
      <div class="flex items-center gap-3">
        <button
          v-if="view !== 'list'"
          class="p-1.5 rounded-lg hover:bg-n-alpha-2 text-n-slate-10 hover:text-n-slate-12 transition-colors"
          @click="goBack"
        >
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/>
          </svg>
        </button>
        <div>
          <h1 class="text-xl font-semibold text-n-slate-12">
            <template v-if="view === 'list'">Campaign Manager</template>
            <template v-else-if="view === 'create'">New Campaign</template>
            <template v-else>{{ focusedCampaign?.name }}</template>
          </h1>
          <p class="text-xs text-n-slate-10 mt-0.5">
            <template v-if="view === 'list'">{{ campaigns.length }} campaign{{ campaigns.length !== 1 ? 's' : '' }}</template>
            <template v-else-if="view === 'create'">Step {{ step }} of 3</template>
            <template v-else>{{ focusedCampaign?.client_count || 0 }} clients &middot; {{ focusedCampaign?.conversion_rate || 0 }}% converted</template>
          </p>
        </div>
      </div>
      <div class="flex items-center gap-2">
        <button
          v-if="view === 'detail'"
          class="flex items-center gap-1.5 px-3 py-1.5 text-sm rounded-lg border border-n-weak hover:bg-n-alpha-1 transition-colors text-n-slate-11"
          @click="exportCsv(focusedCampaign?.clients, focusedCampaign?.name)"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4"/>
          </svg>
          Export CSV
        </button>
        <button
          v-if="view === 'list'"
          class="flex items-center gap-2 px-4 py-2 text-sm font-medium rounded-lg bg-woot-600 hover:bg-woot-700 text-white transition-colors"
          @click="view = 'create'; resetCreate();"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4"/>
          </svg>
          New Campaign
        </button>
      </div>
    </div>

    <!-- ── LIST VIEW ────────────────────────────────────────────────────── -->
    <div v-if="view === 'list'" class="flex-1 overflow-y-auto">
    <div class="max-w-5xl mx-auto px-6 py-6">

      <div v-if="loadingList" class="flex items-center justify-center h-48 text-n-slate-10">Loading...</div>

      <div v-else-if="campaigns.length === 0" class="flex flex-col items-center justify-center h-64 text-n-slate-10">
        <svg class="w-16 h-16 mb-4 opacity-25" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"/>
        </svg>
        <p class="font-medium text-n-slate-12">No campaigns yet</p>
        <p class="text-sm mt-1">Create your first campaign to target insurance clients.</p>
        <button
          class="mt-4 px-4 py-2 text-sm font-medium rounded-lg bg-woot-600 hover:bg-woot-700 text-white transition-colors"
          @click="view = 'create'"
        >Create Campaign</button>
      </div>

      <div v-else class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
        <div
          v-for="c in campaigns"
          :key="c.id"
          class="rounded-xl border border-n-weak hover:border-woot-300 hover:shadow-sm transition-all cursor-pointer group relative bg-white dark:bg-n-solid-2"
          @click="openCampaign(c.id)"
        >
          <button
            class="absolute top-3 right-3 p-1.5 rounded-lg opacity-0 group-hover:opacity-100 hover:bg-red-50 text-n-slate-10 hover:text-red-600 transition-all z-10"
            title="Delete campaign"
            @click.stop="removeCampaign(c.id)"
          >
            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"/>
            </svg>
          </button>

          <div class="p-5">
            <div class="flex items-center gap-2 mb-3 flex-wrap">
              <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="TYPE_COLOR[c.campaign_type]">
                {{ label(c.campaign_type) }}
              </span>
              <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="CAM_STATUS[c.status]">
                {{ label(c.status) }}
              </span>
            </div>

            <h3 class="font-semibold text-n-slate-12 mb-1 pr-8 leading-snug">{{ c.name }}</h3>
            <p v-if="c.description" class="text-xs text-n-slate-10 mb-2 line-clamp-2">{{ c.description }}</p>

            <div class="flex items-center gap-5 text-sm mt-4 pt-3 border-t border-n-weak">
              <div>
                <div class="text-xl font-bold text-n-slate-12">{{ c.client_count }}</div>
                <div class="text-xs text-n-slate-10">Clients</div>
              </div>
              <div>
                <div class="text-xl font-bold text-green-600">{{ c.conversion_rate }}%</div>
                <div class="text-xs text-n-slate-10">Converted</div>
              </div>
              <div v-if="c.budget">
                <div class="text-sm font-semibold text-n-slate-12">{{ fmtCur(c.budget) }}</div>
                <div class="text-xs text-n-slate-10">Budget</div>
              </div>
            </div>

            <div class="flex items-center gap-1.5 text-xs text-n-slate-10 mt-3">
              <svg class="w-3.5 h-3.5 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <rect x="3" y="4" width="18" height="18" rx="2" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
                <line x1="16" y1="2" x2="16" y2="6" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
                <line x1="8" y1="2" x2="8" y2="6" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
                <line x1="3" y1="10" x2="21" y2="10" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
              </svg>
              <span>Created {{ fmtDate(c.created_at) }}</span>
              <template v-if="c.start_date || c.end_date">
                <span class="text-n-weak">·</span>
                <span>{{ fmtDate(c.start_date) }}{{ c.end_date ? ` – ${fmtDate(c.end_date)}` : '' }}</span>
              </template>
            </div>
          </div>
        </div>
      </div>
    </div>
    </div>

    <!-- ── CREATE WIZARD ─────────────────────────────────────────────────── -->
    <div v-else-if="view === 'create'" class="flex-1 flex flex-col overflow-hidden">

      <!-- Step bar -->
      <div class="px-6 py-3 border-b border-n-weak flex items-center gap-3 flex-shrink-0 bg-n-alpha-1">
        <template v-for="i in 3" :key="i">
          <div class="flex items-center gap-2">
            <div
              class="w-7 h-7 rounded-full flex items-center justify-center text-xs font-bold flex-shrink-0 transition-colors"
              :class="step === i ? 'bg-woot-600 text-white' : step > i ? 'bg-green-500 text-white' : 'bg-n-alpha-2 text-n-slate-10'"
            >
              <svg v-if="step > i" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <polyline stroke-linecap="round" stroke-linejoin="round" stroke-width="3" points="20 6 9 17 4 12"/>
              </svg>
              <span v-else>{{ i }}</span>
            </div>
            <span class="text-xs font-medium hidden sm:block" :class="step >= i ? 'text-n-slate-12' : 'text-n-slate-10'">
              {{ ['Search Clients','Select Clients','Campaign Details'][i - 1] }}
            </span>
          </div>
          <div v-if="i < 3" class="flex-1 h-0.5 bg-n-weak max-w-12" />
        </template>
      </div>

      <div class="flex-1 overflow-y-auto">

        <!-- Step 1: Filters -->
        <div v-if="step === 1" class="p-6 max-w-2xl mx-auto">
          <p class="text-sm text-n-slate-10 mb-6">All fields are optional. Leave blank to search all clients.</p>


          <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Policy Type</label>
              <select v-model="filters.policy_type"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300">
                <option value="">All</option>
                <option value="FAICOMB">FAICOMB</option>
                <option value="BSCCOMB">BSCCOMB</option>
                <option value="MTFLEET">MTFLEET</option>
                <option value="BCOCOMB">BCOCOMB</option>
                <option value="PROFIND">PROFIND</option>
                <option value="DOMCOMB">DOMCOMB</option>
                <option value="MARHULL">MARHULL</option>
                <option value="MOTCOMB">MOTCOMB</option>
                <option value="EEQ">EEQ</option>
                <option value="MAROPEN">MAROPEN</option>
                <option value="MTRADERS">MTRADERS</option>
                <option value="BONDGUAR">BONDGUAR</option>
                <option value="CAR">CAR</option>
                <option value="ELECTRIC">ELECTRIC</option>
                <option value="ASSETSP">ASSETSP</option>
                <option value="CARP">CARP</option>
                <option value="EARP">EARP</option>
                <option value="PLANT">PLANT</option>
                <option value="MBDP">MBDP</option>
                <option value="CREDIT">CREDIT</option>
                <option value="UMBRELLA">UMBRELLA</option>
                <option value="HAIL">HAIL</option>
                <option value="OCIP">OCIP</option>
                <option value="CLIP">CLIP</option>
                <option value="GIPI">GIPI</option>
                <option value="SALP">SALP</option>
                <option value="DOLP">DOLP</option>
                <option value="ELIP">ELIP</option>
                <option value="DROUGHT">DROUGHT</option>
                <option value="AVIATION">AVIATION</option>
                <option value="FARM">FARM</option>
                <option value="FCIP">FCIP</option>
                <option value="FGIP">FGIP</option>
                <option value="AIRCRAFT">AIRCRAFT</option>
                <option value="HOSP2024">HOSP2024</option>
              </select>
            </div>
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Business Type</label>
              <select v-model="filters.business_type"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300">
                <option value="">All</option>
                <option value="DIRECT">Direct</option>
                <option value="INDIRECT">Indirect</option>
                <option value="COIN LEAD">Coin Leader</option>
                <option value="COIN FOLL">Coin Follower</option>
                <option value="IN FAC">In Faculty</option>
                <option value="IN TREAT">In Treaty</option>
                <option value="AGENCY">Agency</option>
              </select>
            </div>
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Expiry From</label>
              <input v-model="filters.expiry_from" type="date"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Expiry To</label>
              <input v-model="filters.expiry_to" type="date"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Min Premium ($)</label>
              <input v-model="filters.min_premium" type="number" min="0" placeholder="0.00"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Max Premium ($)</label>
              <input v-model="filters.max_premium" type="number" min="0" placeholder="No limit"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>
            <div class="sm:col-span-2">
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">
                Expiring Within (days)
                <span class="font-normal normal-case text-n-slate-10 ml-1">— overrides date range when set</span>
              </label>
              <input v-model="filters.days_to_expiry" type="number" min="1" placeholder="e.g. 30"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>
          </div>

          <!-- Quick presets -->
          <div class="mt-5">
            <p class="text-xs font-semibold text-n-slate-11 uppercase tracking-wide mb-2">Quick Presets</p>
            <div class="flex flex-wrap gap-2">
              <button class="px-3 py-1.5 text-xs rounded-full border border-n-weak hover:bg-n-alpha-2 text-n-slate-11 transition-colors"
                @click="Object.assign(filters, { days_to_expiry: '30', expiry_from:'', expiry_to:'' })">
                Expiring in 30 days
              </button>
              <button class="px-3 py-1.5 text-xs rounded-full border border-n-weak hover:bg-n-alpha-2 text-n-slate-11 transition-colors"
                @click="(() => { const f = new Date(); f.setDate(f.getDate()-90); Object.assign(filters, { expiry_from: f.toISOString().slice(0,10), expiry_to: new Date().toISOString().slice(0,10), days_to_expiry:'' }) })()">
                Expired last 90 days
              </button>
              <button class="px-3 py-1.5 text-xs rounded-full border border-n-weak hover:bg-n-alpha-2 text-n-slate-11 transition-colors"
                @click="Object.assign(filters, { min_premium: '5000', days_to_expiry:'', expiry_from:'', expiry_to:'' })">
                High value (Premium &gt; $5,000)
              </button>
              <button class="px-3 py-1.5 text-xs rounded-full border border-n-weak hover:bg-n-alpha-2 text-n-slate-11 transition-colors"
                @click="Object.assign(filters, { business_type:'DIRECT', days_to_expiry:'30', min_premium:'', expiry_from:'', expiry_to:'' })">
                Direct renewals (30 days)
              </button>
            </div>
          </div>

          <div v-if="searchError" class="mt-4 px-4 py-3 rounded-lg bg-red-50 border border-red-200 text-red-700 text-sm">
            {{ searchError }}
          </div>

          <div class="flex justify-end mt-8">
            <button
              class="flex items-center gap-2 px-6 py-2.5 text-sm font-medium rounded-lg bg-woot-600 hover:bg-woot-700 text-white transition-colors disabled:opacity-60"
              :disabled="searching"
              @click="doSearch"
            >
              <svg v-if="searching" class="w-4 h-4 animate-spin" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z"/>
              </svg>
              <svg v-else class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <circle cx="11" cy="11" r="8" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
                <line x1="21" y1="21" x2="16.65" y2="16.65" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/>
              </svg>
              {{ searching ? 'Searching...' : 'Search Clients' }}
            </button>
          </div>
        </div>

        <!-- Step 2: Select clients -->
        <div v-else-if="step === 2" class="p-6 max-w-5xl mx-auto">
          <div class="flex items-center justify-between mb-4 flex-wrap gap-3">
            <div class="flex items-center gap-3">
              <p class="text-sm text-n-slate-10">
                <span class="font-semibold text-n-slate-12">{{ searchResults.length }}</span> clients found
                <template v-if="selectedClients.size > 0">
                  &nbsp;·&nbsp;<span class="font-semibold text-woot-600">{{ selectedClients.size }}</span> selected
                </template>
              </p>
            </div>
            <div class="flex items-center gap-2">
              <button class="px-3 py-1.5 text-xs rounded-lg border border-n-weak hover:bg-n-alpha-1 text-n-slate-11 transition-colors" @click="step = 1">
                ← Refine Search
              </button>
              <button
                v-if="searchResults.length"
                class="px-3 py-1.5 text-xs rounded-lg border border-n-weak hover:bg-n-alpha-1 text-n-slate-11 transition-colors"
                @click="exportCsv(searchResults, 'search_results')"
              >Export CSV</button>
            </div>
          </div>

          <div v-if="searchResults.length === 0" class="flex items-center justify-center h-40 text-n-slate-10">
            No results found. Try different search settings.
          </div>

          <div v-else class="rounded-lg border border-n-weak overflow-x-auto">
            <table class="min-w-full text-sm">
              <thead class="bg-n-alpha-1 border-b border-n-weak">
                <tr>
                  <th class="px-4 py-3 w-10">
                    <input type="checkbox" :checked="allSelected" class="rounded cursor-pointer" @change="toggleAll"/>
                  </th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Client</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Policy No.</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Type</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Expiry</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Premium</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Contact</th>
                  <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Status</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-n-weak">
                <tr
                  v-for="r in searchResults"
                  :key="r.PolicyNumber"
                  class="hover:bg-n-alpha-1 transition-colors cursor-pointer"
                  :class="selectedClients.has(r.PolicyNumber) ? 'bg-woot-25' : ''"
                  @click="toggleClient(r.PolicyNumber)"
                >
                  <td class="px-4 py-3">
                    <input type="checkbox" :checked="selectedClients.has(r.PolicyNumber)" class="rounded cursor-pointer" @click.stop @change="toggleClient(r.PolicyNumber)"/>
                  </td>
                  <td class="px-4 py-3">
                    <div class="font-medium text-n-slate-12">{{ r.ClientName }}</div>
                    <div v-if="r.FirstName" class="text-xs text-n-slate-10">{{ r.FirstName }}</div>
                  </td>
                  <td class="px-4 py-3 font-mono text-xs text-n-slate-11">{{ r.PolicyNumber }}</td>
                  <td class="px-4 py-3 text-n-slate-11">{{ r.PolicyType }}</td>
                  <td class="px-4 py-3">
                    <div class="text-n-slate-12">{{ fmtDate(r.ExpiryDate) }}</div>
                    <div class="text-xs" :class="(r.DaysUntilExpiry ?? 999) < 0 ? 'text-red-500' : (r.DaysUntilExpiry ?? 999) <= 30 ? 'text-amber-600' : 'text-n-slate-10'">
                      {{ (r.DaysUntilExpiry ?? null) === null ? '' : r.DaysUntilExpiry < 0 ? `${Math.abs(r.DaysUntilExpiry)}d ago` : `${r.DaysUntilExpiry}d left` }}
                    </div>
                  </td>
                  <td class="px-4 py-3 font-medium text-n-slate-12">{{ fmtCur(r.Premium) }}</td>
                  <td class="px-4 py-3 text-n-slate-11 text-xs">{{ r.ContactNumber || '—' }}</td>
                  <td class="px-4 py-3">
                    <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="POL_STATUS[r.Status] || 'bg-slate-100 text-slate-700'">
                      {{ r.Status }}
                    </span>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <div class="flex justify-between mt-6">
            <button class="px-4 py-2 text-sm rounded-lg border border-n-weak hover:bg-n-alpha-1 text-n-slate-11 transition-colors" @click="step = 1">← Back</button>
            <button
              class="flex items-center gap-2 px-6 py-2.5 text-sm font-medium rounded-lg bg-woot-600 hover:bg-woot-700 text-white transition-colors disabled:opacity-60"
              :disabled="selectedClients.size === 0"
              @click="step = 3"
            >
              Continue with {{ selectedClients.size }} client{{ selectedClients.size !== 1 ? 's' : '' }} →
            </button>
          </div>
        </div>

        <!-- Step 3: Campaign details -->
        <div v-else-if="step === 3" class="p-6 max-w-2xl mx-auto">
          <div class="rounded-xl border border-n-weak bg-n-alpha-1 p-4 mb-6 flex items-center gap-4">
            <div class="w-10 h-10 rounded-full bg-woot-100 flex items-center justify-center flex-shrink-0">
              <svg class="w-5 h-5 text-woot-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0z"/>
              </svg>
            </div>
            <div>
              <div class="font-semibold text-n-slate-12">{{ selectedClients.size }} clients ready</div>
              <div class="text-xs text-n-slate-10">All will be added with status "Pending"</div>
            </div>
          </div>

          <div class="space-y-5">
            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">
                Campaign Name <span class="text-red-500">*</span>
              </label>
              <input v-model="form.name" type="text" placeholder="e.g. June 2026 Renewal Drive"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>

            <div class="grid grid-cols-2 gap-4">
              <div>
                <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Campaign Type</label>
                <select v-model="form.campaign_type"
                  class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300">
                  <option value="renewal">Renewal</option>
                  <option value="winback">Win-back</option>
                  <option value="upsell">Upsell</option>
                  <option value="acquisition">Acquisition</option>
                </select>
              </div>
              <div>
                <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Status</label>
                <select v-model="form.status"
                  class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300">
                  <option value="active">Active</option>
                  <option value="draft">Draft</option>
                  <option value="completed">Completed</option>
                </select>
              </div>
            </div>

            <div class="grid grid-cols-2 gap-4">
              <div>
                <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">Start Date</label>
                <input v-model="form.start_date" type="date"
                  class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
              </div>
              <div>
                <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">End Date</label>
                <input v-model="form.end_date" type="date"
                  class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
              </div>
            </div>

            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">
                Budget ($) <span class="font-normal normal-case text-n-slate-10">(optional)</span>
              </label>
              <input v-model="form.budget" type="number" min="0" placeholder="0.00"
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300"/>
            </div>

            <div>
              <label class="block text-xs font-semibold text-n-slate-11 mb-1.5 uppercase tracking-wide">
                Description <span class="font-normal normal-case text-n-slate-10">(optional)</span>
              </label>
              <textarea v-model="form.description" rows="3" placeholder="Campaign objectives and notes..."
                class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm bg-white dark:bg-n-solid-2 text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-woot-300 resize-none"/>
            </div>
          </div>

          <div class="flex justify-between mt-8">
            <button class="px-4 py-2 text-sm rounded-lg border border-n-weak hover:bg-n-alpha-1 text-n-slate-11 transition-colors" @click="step = 2">← Back</button>
            <button
              class="flex items-center gap-2 px-6 py-2.5 text-sm font-medium rounded-lg bg-woot-600 hover:bg-woot-700 text-white transition-colors disabled:opacity-60"
              :disabled="saving || !form.name.trim()"
              @click="saveNewCampaign"
            >
              <svg v-if="saving" class="w-4 h-4 animate-spin" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z"/>
              </svg>
              {{ saving ? 'Saving...' : 'Create Campaign' }}
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- ── DETAIL VIEW ────────────────────────────────────────────────────── -->
    <div v-else-if="view === 'detail' && focusedCampaign" class="flex-1 overflow-y-auto">
    <div class="max-w-5xl mx-auto px-6 py-6">

      <!-- Stats row -->
      <div class="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
        <div class="rounded-xl border border-n-weak p-4 text-center bg-white dark:bg-n-solid-2">
          <div class="text-2xl font-bold text-n-slate-12">{{ focusedCampaign.client_count }}</div>
          <div class="text-xs text-n-slate-10 mt-1">Total Clients</div>
        </div>
        <div class="rounded-xl border border-n-weak p-4 text-center bg-white dark:bg-n-solid-2">
          <div class="text-2xl font-bold text-green-600">{{ focusedCampaign.conversion_rate }}%</div>
          <div class="text-xs text-n-slate-10 mt-1">Conversion Rate</div>
        </div>
        <div class="rounded-xl border border-n-weak p-4 text-center bg-white dark:bg-n-solid-2">
          <div class="text-2xl font-bold text-blue-600">{{ focusedCampaign.clients?.filter(c => c.status === 'contacted').length || 0 }}</div>
          <div class="text-xs text-n-slate-10 mt-1">Contacted</div>
        </div>
        <div class="rounded-xl border border-n-weak p-4 text-center bg-white dark:bg-n-solid-2">
          <div class="text-2xl font-bold text-n-slate-11">{{ focusedCampaign.clients?.filter(c => c.status === 'pending').length || 0 }}</div>
          <div class="text-xs text-n-slate-10 mt-1">Pending</div>
        </div>
      </div>

      <!-- Clients section -->
      <div class="flex items-center justify-between mb-4">
        <h2 class="font-semibold text-n-slate-12">Clients</h2>
        <div class="flex items-center gap-2">
          <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="TYPE_COLOR[focusedCampaign.campaign_type]">
            {{ label(focusedCampaign.campaign_type) }}
          </span>
          <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="CAM_STATUS[focusedCampaign.status]">
            {{ label(focusedCampaign.status) }}
          </span>
        </div>
      </div>

      <div v-if="!focusedCampaign.clients?.length" class="flex items-center justify-center h-32 text-n-slate-10 rounded-xl border border-n-weak">
        No clients in this campaign.
      </div>

      <div v-else class="rounded-lg border border-n-weak overflow-x-auto">
        <table class="min-w-full text-sm">
          <thead class="bg-n-alpha-1 border-b border-n-weak">
            <tr>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Client</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Policy No.</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Type</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Expiry</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Premium</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Contact</th>
              <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Outreach Status</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-n-weak">
            <tr v-for="cl in focusedCampaign.clients" :key="cl.id" class="hover:bg-n-alpha-1 transition-colors">
              <td class="px-4 py-3">
                <div class="font-medium text-n-slate-12">{{ cl.client_name }}</div>
                <div v-if="cl.first_name" class="text-xs text-n-slate-10">{{ cl.first_name }}</div>
              </td>
              <td class="px-4 py-3 font-mono text-xs text-n-slate-11">{{ cl.policy_number }}</td>
              <td class="px-4 py-3 text-n-slate-11">{{ cl.policy_type }}</td>
              <td class="px-4 py-3 text-n-slate-12 whitespace-nowrap">{{ fmtDate(cl.expiry_date) }}</td>
              <td class="px-4 py-3 font-medium text-n-slate-12 whitespace-nowrap">{{ fmtCur(cl.premium) }}</td>
              <td class="px-4 py-3 text-n-slate-11 text-xs">{{ cl.contact_number || '—' }}</td>
              <td class="px-4 py-3">
                <select
                  :value="cl.status"
                  class="text-xs rounded-lg border border-n-weak px-2 py-1.5 focus:outline-none focus:ring-1 focus:ring-woot-300 cursor-pointer"
                  :class="CLI_STATUS[cl.status]"
                  @change="setClientStatus(cl.id, $event.target.value)"
                >
                  <option value="pending">Pending</option>
                  <option value="contacted">Contacted</option>
                  <option value="converted">Converted</option>
                  <option value="not_interested">Not Interested</option>
                </select>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Search criteria used -->
      <div v-if="focusedCampaign.search_criteria && Object.keys(focusedCampaign.search_criteria).some(k => focusedCampaign.search_criteria[k])" class="mt-6">
        <h3 class="font-medium text-n-slate-12 mb-3 text-sm">Search Criteria Used</h3>
        <div class="flex flex-wrap gap-2">
          <span
            v-for="[k, v] in Object.entries(focusedCampaign.search_criteria).filter(([, v]) => v)"
            :key="k"
            class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs bg-n-alpha-2 text-n-slate-11 border border-n-weak"
          >
            <span class="font-medium">{{ label(k.replace(/_/g,' ')) }}:</span>
            <span>{{ v }}</span>
          </span>
        </div>
      </div>
    </div>
    </div>

  </div>
</template>
