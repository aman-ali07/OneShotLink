<template>
  <section class="ots-panel mx-auto max-w-2xl overflow-hidden" aria-labelledby="not-found-heading">
    <div class="flex items-center gap-3 border-b border-border px-6 py-4">
      <span class="ots-eyebrow shrink-0">Off the map</span>
      <span class="ots-rule flex-1" aria-hidden="true" />
    </div>
    <div class="ots-enter space-y-4 px-6 py-8">
      <h1 id="not-found-heading" class="ots-title-compact">Page not found</h1>
      <p class="leading-relaxed text-muted">
        That page does not exist. If you were opening a secret link, ask the sender for a new one.
      </p>
      <RouterLink to="/" class="ots-link">Share a secret</RouterLink>
    </div>
  </section>
</template>
