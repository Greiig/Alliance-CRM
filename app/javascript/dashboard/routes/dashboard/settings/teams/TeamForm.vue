<script>
import { required, minLength } from '@vuelidate/validators';
import { useVuelidate } from '@vuelidate/core';
import { mapGetters } from 'vuex';
import FormInput from 'v3/components/Form/Input.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';

const EMAIL_CHANNEL_TYPE = 'Channel::Email';

export default {
  components: { NextButton, FormInput },

  props: {
    onSubmit: { type: Function, default: () => {} },
    submitInProgress: { type: Boolean, default: false },
    formData: { type: Object, default: () => ({}) },
    submitButtonText: { type: String, default: '' },
  },

  setup() {
    return { v$: useVuelidate() };
  },

  data() {
    const fd = this.formData || {};
    return {
      title: fd.name || '',
      description: fd.description || '',
      allowAutoAssign: fd.allow_auto_assign !== undefined ? fd.allow_auto_assign : true,
      inboxId: fd.inbox_id || null,
    };
  },

  validations() {
    return {
      title: { required, minLength: minLength(2) },
      description: {},
    };
  },

  computed: {
    ...mapGetters({ allInboxes: 'inboxes/getInboxes' }),
    emailInboxes() {
      return (this.allInboxes || []).filter(
        inbox => inbox.channel_type === EMAIL_CHANNEL_TYPE
      );
    },
  },

  mounted() {
    this.$store.dispatch('inboxes/get');
  },

  methods: {
    handleSubmit() {
      this.v$.$touch();
      if (this.v$.$invalid) return;
      this.onSubmit({
        name: this.title,
        description: this.description,
        allow_auto_assign: this.allowAutoAssign,
        inbox_id: this.inboxId || null,
      });
    },
  },
};
</script>

<template>
  <div class="flex-shrink-0 w-full">
    <form class="mx-0 grid gap-4" @submit.prevent="handleSubmit">
      <FormInput
        v-model="title"
        name="title"
        spacing="compact"
        :label="$t('TEAMS_SETTINGS.FORM.NAME.LABEL')"
        :placeholder="$t('TEAMS_SETTINGS.FORM.NAME.PLACEHOLDER')"
        :has-error="v$.title.$error"
        :error-message="v$.title.$error ? v$.title.$errors[0].$message : ''"
        @blur="v$.title.$touch"
      />
      <FormInput
        v-model="description"
        name="description"
        spacing="compact"
        :label="$t('TEAMS_SETTINGS.FORM.DESCRIPTION.LABEL')"
        :placeholder="$t('TEAMS_SETTINGS.FORM.DESCRIPTION.PLACEHOLDER')"
        :has-error="v$.description.$error"
        :error-message="v$.description.$error ? v$.description.$errors[0].$message : ''"
        @blur="v$.description.$touch"
      />

      <div class="grid gap-1">
        <label class="mb-1 block text-sm font-medium text-n-slate-12">
          {{ $t('TEAMS_SETTINGS.FORM.EMAIL_INBOX.LABEL') }}
        </label>
        <select
          v-model="inboxId"
          class="w-full rounded-lg border border-n-weak bg-n-alpha-1 px-3 py-2 text-sm text-n-slate-12 focus:border-woot-500 focus:outline-none"
        >
          <option :value="null">
            {{ $t('TEAMS_SETTINGS.FORM.EMAIL_INBOX.PLACEHOLDER') }}
          </option>
          <option
            v-for="inbox in emailInboxes"
            :key="inbox.id"
            :value="inbox.id"
          >
            {{ inbox.name }}
          </option>
        </select>
        <p v-if="emailInboxes.length === 0" class="mt-1 text-xs text-n-slate-11">
          {{ $t('TEAMS_SETTINGS.FORM.EMAIL_INBOX.NO_INBOXES') }}
        </p>
      </div>

      <div class="flex w-full items-center gap-2">
        <input v-model="allowAutoAssign" type="checkbox" :value="true" />
        <label>{{ $t('TEAMS_SETTINGS.FORM.AUTO_ASSIGN.LABEL') }}</label>
      </div>

      <div class="flex w-full flex-row justify-end gap-2 px-0 py-2">
        <div class="w-full">
          <NextButton
            type="submit"
            :label="submitButtonText"
            :disabled="v$.title.$invalid || submitInProgress"
            :is-loading="submitInProgress"
          />
        </div>
      </div>
    </form>
  </div>
</template>
