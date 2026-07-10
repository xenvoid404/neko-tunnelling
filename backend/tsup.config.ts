import { execSync } from 'node:child_process';
import { defineConfig } from 'tsup';

export default defineConfig({
  entry: ['src/index.ts'],
  format: ['esm'],
  target: 'node24',
  clean: true,
  sourcemap: false,
  bundle: true,
  skipNodeModulesBundle: true,
  splitting: true,
  minify: true,
  dts: false,
  onSuccess: async () => {
    console.log('Memulai proses obfuscation...');
    try {
      execSync(
        'npx javascript-obfuscator ./dist --output ./dist ' +
          '--compact true ' +
          '--control-flow-flattening true ' +
          '--control-flow-flattening-threshold 0.7 ' +
          '--dead-code-injection true ' +
          '--dead-code-injection-threshold 0.4 ' +
          '--string-array true ' +
          '--string-array-encoding rc4 ' +
          '--disable-console-output false',
        { stdio: 'inherit' },
      );
      console.log('Obfuscation selesai!');
    } catch (error) {
      console.error('Proses obfuscation gagal:', error);
      process.exit(1);
    }
  },
});
