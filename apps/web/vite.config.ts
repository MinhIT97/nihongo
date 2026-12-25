import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [react(), tailwindcss()],
  build: {
    rolldownOptions: {
      output: {
        codeSplitting: {
          groups: [
            {
              name: 'react-vendor',
              test: /node_modules[\\/](react|react-dom|scheduler)[\\/]/,
            },
            {
              name: 'ui-icons',
              test: /node_modules[\\/]lucide-react[\\/]/,
            },
            {
              name: 'datasets-n5',
              test: /src[\\/]datasets[\\/].*(kana|_n5)\.json$/,
            },
            {
              name: 'datasets-n4-n1',
              test: /src[\\/]datasets[\\/].*_n[1-4]\.json$/,
            },
          ],
        },
      },
    },
  },
})
