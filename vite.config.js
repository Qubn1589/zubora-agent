import { defineConfig } from 'vite';
import { resolve } from 'path';

export default defineConfig({
    server: {
        host: true, // Expose to network for mobile testing
        port: 3000,
    },
    build: {
        outDir: 'dist',
        rollupOptions: {
            input: {
                main: resolve(__dirname, 'index.html'),
                zubora: resolve(__dirname, 'src/liff/zubora/index.html'),
            },
        },
    },
});
