<script setup>
import { reactive, computed } from 'vue';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { INBOX_TYPES } from 'dashboard/helper/inbox';

import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import TagMultiSelectComboBox from 'dashboard/components-next/combobox/TagMultiSelectComboBox.vue';

const emit = defineEmits(['close']);

const store = useStore();
const allInboxes = useMapGetter('inboxes/getInboxes');
const labels = useMapGetter('labels/getLabels');
const uiFlags = useMapGetter('campaigns/getUIFlags');
const isCreating = computed(() => uiFlags.value.isCreating);

const emailInboxes = computed(() =>
  (allInboxes.value || []).filter(i => i.channel_type === INBOX_TYPES.EMAIL)
);

const inboxOptions = computed(() =>
  emailInboxes.value.map(i => ({ value: i.id, label: i.name }))
);

const audienceOptions = computed(() =>
  (labels.value || []).map(l => ({ value: l.id, label: l.title }))
);

const currentDateTime = computed(() => {
  const now = new Date();
  return new Date(now.getTime() - now.getTimezoneOffset() * 60000)
    .toISOString()
    .slice(0, 16);
});

const state = reactive({
  title: '',
  subject: '',
  message: '',
  inboxId: null,
  scheduledAt: '',
  selectedAudience: [],
  errors: {},
});

function validate() {
  const e = {};
  if (!state.title.trim()) e.title = 'Title is required';
  if (!state.subject.trim()) e.subject = 'Subject is required';
  if (!state.message.trim()) e.message = 'Message is required';
  if (!state.inboxId) e.inboxId = 'Please select an email inbox';
  if (!state.scheduledAt) e.scheduledAt = 'Scheduled date is required';
  if (!state.selectedAudience.length) e.selectedAudience = 'Select at least one audience label';
  state.errors = e;
  return !Object.keys(e).length;
}

async function handleSubmit() {
  if (!validate()) return;
  try {
    await store.dispatch('campaigns/create', {
      title: state.title,
      message: state.message,
      description: state.subject,
      inbox_id: state.inboxId,
      scheduled_at: new Date(state.scheduledAt).toISOString(),
      audience: state.selectedAudience.map(id => ({ id, type: 'Label' })),
      template_params: { subject: state.subject },
    });
    useAlert('Email campaign created successfully.');
    emit('close');
  } catch (err) {
    const msg =
      err?.response?.data?.message ||
      err?.response?.data?.errors?.join(', ') ||
      'Failed to create campaign. Ensure an email inbox is configured.';
    useAlert(msg);
  }
}
</script>

<template>
  <div
    class="fixed inset-0 z-50 flex items-center justify-center bg-black/40"
    @click.self="emit('close')"
  >
    <div class="bg-white dark:bg-n-solid-2 rounded-2xl shadow-xl w-full max-w-lg mx-4 flex flex-col">

      <!-- Header -->
      <div class="flex items-center justify-between px-6 py-4 border-b border-n-weak flex-shrink-0">
        <div class="flex items-center gap-3">
          <div class="w-9 h-9 rounded-full bg-blue-100 flex items-center justify-center">
            <svg class="w-5 h-5 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z"/>
            </svg>
          </div>
          <div class="font-semibold text-n-slate-12">New Email Campaign</div>
        </div>
        <button
          class="text-n-slate-10 hover:text-n-slate-12 p-1 rounded-lg hover:bg-n-alpha-1 transition-colors"
          @click="emit('close')"
        >
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
          </svg>
        </button>
      </div>

      <!-- Body -->
      <div class="px-6 py-4 flex flex-col gap-4 overflow-y-auto max-h-[65vh]">

        <Input
          v-model="state.title"
          label="Campaign Title"
          placeholder="e.g. Q3 Motor Insurance Promo"
          :message="state.errors.title"
          :message-type="state.errors.title ? 'error' : 'info'"
        />

        <Input
          v-model="state.subject"
          label="Email Subject"
          placeholder="e.g. Exclusive insurance offer for you"
          :message="state.errors.subject"
          :message-type="state.errors.subject ? 'error' : 'info'"
        />

        <TextArea
          v-model="state.message"
          label="Message Body"
          placeholder="Write your email campaign message here..."
          show-character-count
          :message="state.errors.message"
          :message-type="state.errors.message ? 'error' : 'info'"
        />

        <div class="flex flex-col gap-1">
          <label class="text-sm font-medium text-n-slate-12">Email Inbox</label>
          <p v-if="!emailInboxes.length" class="text-xs text-amber-600 mt-1">
            No email inboxes found. Please configure an email inbox in Settings first.
          </p>
          <ComboBox
            v-else
            v-model="state.inboxId"
            :options="inboxOptions"
            placeholder="Select email inbox"
            :has-error="!!state.errors.inboxId"
            :message="state.errors.inboxId"
            class="[&>div>button]:bg-n-alpha-black2 [&>div>button:not(.focused)]:dark:outline-n-weak [&>div>button:not(.focused)]:hover:!outline-n-slate-6"
          />
        </div>

        <div class="flex flex-col gap-1">
          <label class="text-sm font-medium text-n-slate-12">Audience (by label)</label>
          <TagMultiSelectComboBox
            v-model="state.selectedAudience"
            :options="audienceOptions"
            label="Audience"
            placeholder="Select contact labels to target"
            :has-error="!!state.errors.selectedAudience"
            :message="state.errors.selectedAudience"
            class="[&>div>button]:bg-n-alpha-black2"
          />
          <p class="text-xs text-n-slate-9">Contacts tagged with the selected labels will receive this campaign.</p>
        </div>

        <Input
          v-model="state.scheduledAt"
          label="Scheduled At"
          type="datetime-local"
          :min="currentDateTime"
          :message="state.errors.scheduledAt"
          :message-type="state.errors.scheduledAt ? 'error' : 'info'"
        />

      </div>

      <!-- Footer -->
      <div class="flex justify-end gap-3 px-6 py-4 border-t border-n-weak flex-shrink-0">
        <button
          class="px-4 py-2 text-sm rounded-lg border border-n-weak text-n-slate-11 hover:bg-n-alpha-1 transition-colors"
          :disabled="isCreating"
          @click="emit('close')"
        >
          Cancel
        </button>
        <Button
          label="Create Campaign"
          :is-loading="isCreating"
          :disabled="isCreating"
          @click="handleSubmit"
        />
      </div>

    </div>
  </div>
</template>
