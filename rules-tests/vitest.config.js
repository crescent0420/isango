import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    // One emulator is shared, so test files run one after another.
    fileParallelism: false,
    testTimeout: 15000,
    hookTimeout: 30000,
  },
});
