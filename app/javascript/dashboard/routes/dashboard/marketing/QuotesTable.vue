<script setup>
import { ref } from 'vue';

defineProps({
  quotes: { type: Array, default: () => [] },
  emptyMessage: { type: String, default: 'No data.' },
  showContactButton: { type: Boolean, default: false },
});

const showComposeModal = ref(false);
const composeType = ref(null);
const composeQuote = ref(null);
const composeMessage = ref('');

function fmt(d) { return d ? new Date(d).toLocaleString() : '—'; }
function premium(t, c) {
  if (t == null) return '—';
  return `${c || 'USD'} ${Number(t).toLocaleString(undefined, { minimumFractionDigits: 2 })}`;
}
const BADGE = {
  new_lead:  'bg-blue-100 text-blue-800',
  contacted: 'bg-yellow-100 text-yellow-800',
  qualified: 'bg-purple-100 text-purple-800',
  proposal:  'bg-orange-100 text-orange-800',
  closing:   'bg-pink-100 text-pink-800',
  won:       'bg-green-100 text-green-800',
  lost:      'bg-red-100 text-red-800',
};
function badge(s) { return BADGE[s] || 'bg-slate-100 text-slate-700'; }
function label(s) {
  return s ? s.replace('_', ' ').replace(/\b\w/g, c => c.toUpperCase()) : s;
}

function openCompose(type, quote) {
  if (type === 'email') {
    const subject = encodeURIComponent(`Follow up: ${quote.product_name} quote`);
    const body = encodeURIComponent(
      `Dear ${quote.name},\n\nThank you for your interest in ${quote.product_name}. We would like to follow up on your quote (Ref: ${quote.reference || '#' + quote.id}).\n\nPlease let us know if you have any questions.\n\nKind regards,\nAlliance Insurance`
    );
    window.location.href = `mailto:${quote.email}?subject=${subject}&body=${body}`;
    return;
  }
  composeType.value = type;
  composeQuote.value = quote;
  composeMessage.value = `Hi ${quote.name}, this is Alliance Insurance following up on your ${quote.product_name} quote (Ref: ${quote.reference || '#' + quote.id}). Please call us to proceed.`;
  showComposeModal.value = true;
}

function sendContact() {
  const q = composeQuote.value;
  if (composeType.value === 'email') {
    const subject = encodeURIComponent(`Follow up: ${q.product_name} quote`);
    const body = encodeURIComponent(composeMessage.value);
    window.open(`mailto:${q.email}?subject=${subject}&body=${body}`, '_blank');
  } else {
    const body = encodeURIComponent(composeMessage.value);
    window.open(`sms:${q.phone}?body=${body}`, '_blank');
  }
  showComposeModal.value = false;
}

function closeModal() {
  showComposeModal.value = false;
  composeQuote.value = null;
  composeMessage.value = '';
}
</script>

<template>
  <div v-if="!quotes.length" class="flex items-center justify-center h-40 text-n-slate-10">
    {{ emptyMessage }}
  </div>

  <div v-else class="w-full overflow-x-auto rounded-lg border border-n-weak">
    <table class="min-w-full text-sm">
      <thead class="bg-n-alpha-1 border-b border-n-weak">
        <tr>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Reference</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Quote ID</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Product</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Client Type</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Customer</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Phone</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Premium</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Status</th>
          <th class="px-4 py-3 text-left font-semibold text-n-slate-11">Submitted At</th>
        </tr>
      </thead>
      <tbody class="divide-y divide-n-weak">
        <tr
          v-for="q in quotes"
          :key="q.id"
          class="hover:bg-n-alpha-1 transition-colors group relative"
        >
          <td class="px-4 py-3 text-n-slate-11 font-mono text-xs">{{ q.reference || '—' }}</td>
          <td class="px-4 py-3 text-n-slate-11">#{{ q.quote_id ?? q.id }}</td>
          <td class="px-4 py-3">
            <div class="font-medium text-n-slate-12">{{ q.product_name }}</div>
            <div class="text-xs text-n-slate-10">{{ q.product_code }}</div>
          </td>
          <td class="px-4 py-3 text-n-slate-11 capitalize">{{ q.client_type || '—' }}</td>
          <td class="px-4 py-3">
            <div class="font-medium text-n-slate-12">{{ q.name }}</div>
            <div class="text-xs text-n-slate-10">{{ q.email }}</div>
          </td>
          <td class="px-4 py-3 text-n-slate-11">{{ q.phone || '—' }}</td>
          <td class="px-4 py-3 font-medium text-n-slate-12">{{ premium(q.premium_total, q.premium_currency) }}</td>
          <td class="px-4 py-3">
            <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" :class="badge(q.status)">
              {{ label(q.status) }}
            </span>
          </td>

          <td class="px-4 py-3 text-xs text-n-slate-10 whitespace-nowrap">
            {{ fmt(q.submitted_at) }}
          </td>

          <!-- Centered top overlay with Follow Up + icons shown directly on hover -->
          <td
            v-if="showContactButton"
            class="p-0 w-0 border-0"
            style="padding:0; width:0; border:none;"
          >
            <div
              class="absolute inset-x-0 top-0 flex justify-center pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 z-20"
              style="transform: translateY(-50%);"
            >
              <div class="pointer-events-auto bg-white/50 dark:bg-n-solid-2/50 backdrop-blur-sm rounded-xl shadow-lg border border-n-weak/50 px-4 py-2 flex flex-col items-center gap-2">
                <span class="text-xs font-semibold text-n-slate-11 whitespace-nowrap">Follow Up</span>
                <div class="flex items-center gap-3">
                  <!-- SMS -->
                  <button
                    class="flex flex-col items-center gap-1 p-1.5 rounded-lg transition-colors"
                    :class="q.phone ? 'hover:bg-green-50' : 'opacity-40 cursor-not-allowed'"
                    :disabled="!q.phone"
                    :title="q.phone || 'No phone'"
                    @click.stop="openCompose('sms', q)"
                  >
                    <div class="w-8 h-8 rounded-full bg-green-50 border border-green-200 flex items-center justify-center">
                      <svg class="w-4 h-4 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 18h.01M8 21l4-4 4 4M3 4.055A9.957 9.957 0 0112 2c5.523 0 10 4.477 10 10a9.957 9.957 0 01-2.055 6.945"/>
                      </svg>
                    </div>
                    <span class="text-xs text-n-slate-10">SMS</span>
                  </button>

                  <!-- Email -->
                  <button
                    class="flex flex-col items-center gap-1 p-1.5 rounded-lg transition-colors"
                    :class="q.email ? 'hover:bg-blue-50' : 'opacity-40 cursor-not-allowed'"
                    :disabled="!q.email"
                    :title="q.email || 'No email'"
                    @click.stop="openCompose('email', q)"
                  >
                    <div class="w-8 h-8 rounded-full bg-blue-50 border border-blue-200 flex items-center justify-center">
                      <svg class="w-4 h-4 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z"/>
                      </svg>
                    </div>
                    <span class="text-xs text-n-slate-10">Email</span>
                  </button>
                </div>
              </div>
            </div>
          </td>
        </tr>
      </tbody>
    </table>
  </div>


  <!-- Compose Modal -->
  <div
    v-if="showComposeModal"
    class="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-40"
    @click.self="closeModal"
  >
    <div class="bg-white dark:bg-n-solid-2 rounded-2xl shadow-xl w-full max-w-lg mx-4">
      <div class="flex items-center justify-between px-6 py-4 border-b border-n-weak">
        <div class="flex items-center gap-3">
          <div class="w-9 h-9 rounded-full flex items-center justify-center" :class="composeType === 'email' ? 'bg-blue-100' : 'bg-green-100'">
            <svg v-if="composeType === 'email'" class="w-5 h-5 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z"/>
            </svg>
            <svg v-else class="w-5 h-5 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 18h.01M8 21l4-4 4 4M3 4.055A9.957 9.957 0 0112 2c5.523 0 10 4.477 10 10a9.957 9.957 0 01-2.055 6.945"/>
            </svg>
          </div>
          <div>
            <div class="font-semibold text-n-slate-12">{{ composeType === 'email' ? 'Send Email' : 'Send SMS' }}</div>
            <div class="text-xs text-n-slate-10">To: {{ composeType === 'email' ? composeQuote?.email : composeQuote?.phone }}</div>
          </div>
        </div>
        <button class="text-n-slate-10 hover:text-n-slate-12 p-1 rounded-lg hover:bg-n-alpha-1" @click="closeModal">
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
          </svg>
        </button>
      </div>

      <div class="px-6 py-4">
        <label class="block text-xs font-semibold text-n-slate-11 mb-2 uppercase tracking-wide">Message</label>
        <textarea
          v-model="composeMessage"
          rows="6"
          class="w-full rounded-lg border border-n-weak px-3 py-2 text-sm text-n-slate-12 focus:outline-none focus:ring-2 focus:ring-blue-300 resize-none bg-n-alpha-1"
        />
      </div>

      <div class="flex justify-end gap-3 px-6 py-4 border-t border-n-weak">
        <button class="px-4 py-2 text-sm rounded-lg border border-n-weak text-n-slate-11 hover:bg-n-alpha-1 transition-colors" @click="closeModal">
          Cancel
        </button>
        <button
          class="px-4 py-2 text-sm rounded-lg font-medium text-white transition-colors"
          :class="composeType === 'email' ? 'bg-blue-600 hover:bg-blue-700' : 'bg-green-600 hover:bg-green-700'"
          @click="sendContact"
        >
          {{ composeType === 'email' ? 'Open in Email Client' : 'Open in SMS App' }}
        </button>
      </div>
    </div>
  </div>
</template>
