<script setup>
import { ref, computed } from 'vue';
import { useStoreGetters, useMapGetter } from 'dashboard/composables/store';
import { useToggle } from '@vueuse/core';
import { vOnClickOutside } from '@vueuse/components';

import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import SMSCampaignDialog from 'dashboard/components-next/Campaigns/Pages/CampaignPage/SMSCampaign/SMSCampaignDialog.vue';
import ConfirmDeleteCampaignDialog from 'dashboard/components-next/Campaigns/Pages/CampaignPage/ConfirmDeleteCampaignDialog.vue';
import EmailCampaignModal from './EmailCampaignModal.vue';

const getters = useStoreGetters();
const uiFlags = useMapGetter('campaigns/getUIFlags');
const isFetching = computed(() => uiFlags.value.isFetching);
const allCampaigns = computed(() => getters['campaigns/getAllCampaigns'].value);

const activeFilter = ref('all');
const FILTERS = [
  { key: 'all', label: 'All' },
  { key: 'sms', label: 'SMS' },
  { key: 'email', label: 'Email' },
  { key: 'live_chat', label: 'Live Chat' },
];

function inboxKind(campaign) {
  const t = campaign.inbox?.channel_type;
  if (t === 'Channel::Email') return 'email';
  if (t === 'Channel::Sms' || t === 'Channel::TwilioSms') return 'sms';
  if (t === 'Channel::WebWidget') return 'live_chat';
  return 'other';
}

const filteredCampaigns = computed(() => {
  if (activeFilter.value === 'all') return allCampaigns.value;
  return allCampaigns.value.filter(c => inboxKind(c) === activeFilter.value);
});

const showNewMenu = ref(false);
const [showSMSDialog, toggleSMSDialog] = useToggle();
const [showEmailModal, toggleEmailModal] = useToggle();

function openSMS() {
  showNewMenu.value = false;
  toggleSMSDialog(true);
}
function openEmail() {
  showNewMenu.value = false;
  toggleEmailModal(true);
}

const confirmDeleteRef = ref(null);
const selectedCampaign = ref(null);

function handleDelete(campaign) {
  selectedCampaign.value = campaign;
  confirmDeleteRef.value.dialogRef.open();
}

function fmtDate(d) {
  if (!d) return '—';
  return new Date(d).toLocaleDateString(undefined, {
    month: 'short', day: 'numeric', year: 'numeric',
  });
}

const TYPE_BADGE = {
  email:     'bg-blue-100 text-blue-700',
  sms:       'bg-green-100 text-green-700',
  live_chat: 'bg-purple-100 text-purple-700',
  other:     'bg-slate-100 text-slate-600',
};
const TYPE_LABEL = {
  email:     'Email',
  sms:       'SMS',
  live_chat: 'Live Chat',
  other:     'Other',
};
const STATUS_BADGE = {
  active:    'bg-teal-100 text-teal-700',
  completed: 'bg-slate-100 text-slate-600',
};
</script>

<template>
  <section class="flex flex-col w-full h-full overflow-hidden bg-n-surface-1">
    <header class="sticky top-0 z-10 px-6">
      <div class="w-full max-w-5xl mx-auto">
        <div class="flex items-center justify-between w-full h-20 gap-2">
          <span class="text-heading-1 text-n-slate-12">Campaign Manager</span>

          <div
            v-on-click-outside="[() => { showNewMenu = false; }, { ignore: [] }]"
            class="relative"
          >
            <Button
              label="New Campaign"
              icon="i-lucide-plus"
              size="sm"
              @click="showNewMenu = !showNewMenu"
            />

            <!-- Type picker dropdown -->
            <div
              v-if="showNewMenu"
              class="absolute top-11 ltr:right-0 rtl:left-0 z-50 bg-n-alpha-3 backdrop-blur-[100px] rounded-xl border border-n-weak shadow-md min-w-[180px] overflow-hidden"
            >
              <button
                class="w-full flex items-center gap-3 px-4 py-3 text-sm text-n-slate-12 hover:bg-n-alpha-1 transition-colors text-left"
                @click="openSMS"
              >
                <span class="w-6 h-6 rounded-full bg-green-100 flex items-center justify-center flex-shrink-0">
                  <svg class="w-3.5 h-3.5 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 18h.01M8 21l4-4 4 4M3 4.055A9.957 9.957 0 0112 2c5.523 0 10 4.477 10 10a9.957 9.957 0 01-2.055 6.945"/>
                  </svg>
                </span>
                SMS Campaign
              </button>
              <button
                class="w-full flex items-center gap-3 px-4 py-3 text-sm text-n-slate-12 hover:bg-n-alpha-1 transition-colors text-left"
                @click="openEmail"
              >
                <span class="w-6 h-6 rounded-full bg-blue-100 flex items-center justify-center flex-shrink-0">
                  <svg class="w-3.5 h-3.5 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z"/>
                  </svg>
                </span>
                Email Campaign
              </button>
            </div>

            <!-- SMS form panel (appears as dropdown below button) -->
            <SMSCampaignDialog
              v-if="showSMSDialog"
              @close="toggleSMSDialog(false)"
            />
          </div>
        </div>
      </div>
    </header>

    <main class="flex-1 px-6 overflow-y-auto">
      <div class="w-full max-w-5xl mx-auto py-4">

        <!-- Filter pills -->
        <div class="flex gap-2 mb-6">
          <button
            v-for="f in FILTERS"
            :key="f.key"
            class="px-4 py-1.5 rounded-full text-sm font-medium transition-colors"
            :class="activeFilter === f.key
              ? 'bg-n-solid-3 text-n-slate-12 shadow-sm'
              : 'text-n-slate-10 hover:bg-n-alpha-1'"
            @click="activeFilter = f.key"
          >
            {{ f.label }}
            <span
              v-if="f.key === 'all'"
              class="ml-1.5 text-xs text-n-slate-10"
            >{{ allCampaigns.length }}</span>
          </button>
        </div>

        <!-- Loading -->
        <div v-if="isFetching" class="flex items-center justify-center py-20 text-n-slate-10">
          <Spinner />
        </div>

        <!-- Empty -->
        <div
          v-else-if="!filteredCampaigns.length"
          class="flex flex-col items-center justify-center py-20 text-n-slate-10 gap-3"
        >
          <svg class="w-12 h-12 opacity-25" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"/>
          </svg>
          <p class="text-sm font-medium">No campaigns found</p>
          <p class="text-xs text-n-slate-9">Create your first campaign using the button above.</p>
        </div>

        <!-- Table -->
        <div v-else class="rounded-xl border border-n-weak overflow-hidden">
          <table class="min-w-full text-sm">
            <thead class="bg-n-alpha-1 border-b border-n-weak">
              <tr>
                <th class="px-4 py-3 text-left text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Title</th>
                <th class="px-4 py-3 text-left text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Type</th>
                <th class="px-4 py-3 text-left text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Inbox</th>
                <th class="px-4 py-3 text-left text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Status</th>
                <th class="px-4 py-3 text-left text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Scheduled</th>
                <th class="px-4 py-3 text-right text-xs font-semibold text-n-slate-11 uppercase tracking-wide">Actions</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-n-weak">
              <tr
                v-for="c in filteredCampaigns"
                :key="c.id"
                class="hover:bg-n-alpha-1 transition-colors"
              >
                <td class="px-4 py-3">
                  <div class="font-medium text-n-slate-12">{{ c.title }}</div>
                  <div v-if="c.description" class="text-xs text-n-slate-10 truncate max-w-xs mt-0.5">{{ c.description }}</div>
                </td>
                <td class="px-4 py-3">
                  <span
                    class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium"
                    :class="TYPE_BADGE[inboxKind(c)]"
                  >{{ TYPE_LABEL[inboxKind(c)] }}</span>
                </td>
                <td class="px-4 py-3 text-xs text-n-slate-11">{{ c.inbox?.name || '—' }}</td>
                <td class="px-4 py-3">
                  <span
                    class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium"
                    :class="STATUS_BADGE[c.campaign_status] || 'bg-slate-100 text-slate-600'"
                  >{{ c.campaign_status === 'active' ? 'Active' : 'Completed' }}</span>
                </td>
                <td class="px-4 py-3 text-xs text-n-slate-10 whitespace-nowrap">{{ fmtDate(c.scheduled_at) }}</td>
                <td class="px-4 py-3 text-right">
                  <Button
                    variant="faded"
                    color="ruby"
                    size="sm"
                    icon="i-lucide-trash"
                    @click="handleDelete(c)"
                  />
                </td>
              </tr>
            </tbody>
          </table>
        </div>

      </div>
    </main>

    <EmailCampaignModal v-if="showEmailModal" @close="toggleEmailModal(false)" />

    <ConfirmDeleteCampaignDialog
      ref="confirmDeleteRef"
      :selected-campaign="selectedCampaign"
    />
  </section>
</template>
