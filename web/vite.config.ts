import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  base: '/Nigel/',
  build: {
    outDir: 'dist',
    assetsInlineLimit: 0,
  },
})
