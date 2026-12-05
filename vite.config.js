import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// BASE_PATH can be set by the deploy workflow (e.g. "/Wishly/" when served from user.github.io/Wishly/;
// the live site uses "/" on https://wishystar.com).
// Locally it stays "/".
export default defineConfig({
  plugins: [react()],
  base: process.env.BASE_PATH || '/',
  build: { chunkSizeWarningLimit: 800 },
})
