<script setup lang="ts">
import { computed } from "vue";

const props = withDefaults(defineProps<{ tone?: "info" | "success" | "danger"; id?: string }>(), {
  tone: "info",
});

const role = computed(() => (props.tone === "danger" ? "alert" : "status"));

const toneClass = computed(() => {
  switch (props.tone) {
    case "success":
      return "border-success/40 bg-success-tint text-success";
    case "danger":
      return "border-danger/40 bg-danger-tint text-danger";
    default:
      return "border-border bg-surface text-muted";
  }
});
</script>

<template>
  <div :id="id" :role="role" :class="['rounded-md border px-4 py-3 text-sm', toneClass]">
    <slot />
  </div>
</template>
