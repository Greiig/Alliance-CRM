<script setup>
import { ref, onMounted } from 'vue';
import BaseTable from 'dashboard/components-next/table/BaseTable.vue';

defineOptions({ name: 'QuotesIndex' });

const quotes = ref([]);
const loading = ref(false);

const headers = [
  'Quote ID',
  'Reference',
  'Product',
  'Client Type',
  'Name',
  'Email',
  'Phone',
  'Premium',
  'Status',
  'Submitted At',
];

const STATUS_STYLES = {
  NEW: 'bg-blue-100 text-blue-800',
  CONTACTED: 'bg-yellow-100 text-yellow-800',
  CONVERTED: 'bg-green-100 text-green-800',
  LOST: 'bg-red-100 text-red-800',
};

function statusStyle(status) {
  return STATUS_STYLES[status] || 'bg-slate-100 text-slate-700';
}

function formatDate(dateStr) {
  if (!dateStr) return '—';
  return new Date(dateStr).toLocaleString();
}

function formatPremium(amount, currency) {
  if (amount == null) return '—';
  return `${currency || ''} ${Number(amount).toLocaleString(undefined, { minimumFractionDigits: 2 })}`.trim();
}

async function fetchQuotes() {
  loading.value = true;
  try {
    const accountId = window.location.pathname.match(/accounts\/(\d+)/)?.[1];
    const { data } = await axios.get(`/api/v1/accounts/${accountId}/quotes`);
    quotes.value = Array.isArray(data) ? data : [];
  } catch {
    quotes.value = [];
  } finally {
    loading.value = false;
  }
}

onMounted(fetchQuotes);
</script>

<template>
  <div class="flex flex-col h-full overflow-hidden">
    <div class="flex items-center justify-between px-6 py-4 border-b border-n-weak">
      <h1 class="text-xl font-semibold text-n-slate-12">Quotes</h1>
    </div>

    <div class="flex-1 overflow-auto px-6 py-4">
      <BaseTable
        :headers="headers"
        :items="quotes"
        :loading="loading"
        no-data-message="No quotes found."
      >
        <template #row="{ items }">
          <tr
            v-for="q in items"
            :key="q.id"
            class="hover:bg-n-alpha-1 transition-colors"
          >
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-11">
              {{ q.quoteId ?? q.id }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-11">
              {{ q.reference || '—' }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4">
              <div class="text-body-main text-n-slate-12 font-medium">{{ q.productName }}</div>
              <div class="text-caption text-n-slate-10">{{ q.productCode }}</div>
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-11 capitalize">
              {{ q.clientType || '—' }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-12 font-medium">
              {{ q.name }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-11">
              {{ q.email }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-11">
              {{ q.phone || '—' }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-12 font-medium">
              {{ formatPremium(q.premiumTotal, q.premiumCurrency) }}
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4">
              <span
                class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium"
                :class="statusStyle(q.status)"
              >
                {{ q.status }}
              </span>
            </td>
            <td class="py-3 ltr:pr-4 rtl:pl-4 text-body-main text-n-slate-10 whitespace-nowrap">
              {{ formatDate(q.submittedAt) }}
            </td>
          </tr>
        </template>
      </BaseTable>
    </div>
  </div>
</template>
