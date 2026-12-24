import { build } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'
import { mkdir, readFile, writeFile } from 'node:fs/promises'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const project = dirname(fileURLToPath(import.meta.url))
const result = await build({
  root: join(project, 'src'),
  configFile: false,
  envFile: false,
  plugins: [vue(), viteSingleFile()],
  build: { write: false, sourcemap: false },
})
const page = result.output.find((item) => item.fileName === 'index.html')
if (!page || !page.source) throw Error('没有生成攻略页面')
const notices = await Promise.all(
  ['vue', 'lucide-vue-next'].map(async (pkg) => {
    const license = new URL('LICENSE', import.meta.resolve(pkg + '/package.json'))
    return pkg + '\n' + (await readFile(license, 'utf8'))
  }),
)
const html = page.source + '\n<!--\n' + notices.join('\n\n').replaceAll('--', '—') + '\n-->\n'
await mkdir(join(project, 'dist'), { recursive: true })
await writeFile(join(project, 'dist', 'Remember11.html'), html)
console.log('Built dist/Remember11.html')
