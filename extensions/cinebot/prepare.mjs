// Assemble the optional module in an empty Docker build directory.
// The original backend/, frontend/ and Flyway migrations remain untouched.
import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const plugin = dirname(fileURLToPath(import.meta.url));
const project = resolve(plugin, '../..');
const destination = process.argv[2] && resolve(process.argv[2]);
if (!destination || existsSync(destination)) {
  throw new Error('Cần một thư mục đích mới cho bản ghép CineBot.');
}
mkdirSync(destination, {recursive:true});
const text = file => readFileSync(file,'utf8').replaceAll('\r\n','\n');
function insertAfter(rel, anchor, addition) {
  const name = join(destination,rel);
  const data = text(name);
  if (data.split(anchor).length !== 2) throw new Error('Kiểm tra vị trí tích hợp CineBot trong ' + rel);
  writeFileSync(name, data.replace(anchor, () => anchor + addition));
}

cpSync(join(project,'backend/src'),join(destination,'backend/src'),{recursive:true});
cpSync(join(project,'frontend'),join(destination,'frontend'),{recursive:true,
  filter: name => !/(^|[\\/])(\.env[^\\/]*|\.next|node_modules|playwright-report|test-results)([\\/]|$)/.test(name)});
for (const [src,part] of [['java','main'],['test','test']]) {
  cpSync(join(plugin,src),join(destination,'backend/src',part,'java/com/cinebooking/chatbot'),{recursive:true});
}
insertAfter('backend/src/main/java/com/cinebooking/config/SecurityConfig.java',
  '                .requestMatchers("/api/auth/**", "/api/payments/vnpay/**", "/api/payments/momo/**").permitAll()\n',
  '                .requestMatchers(HttpMethod.POST, "/api/chatbot/message").permitAll()\n');
insertAfter('backend/src/main/resources/application.yml',
  '  frontend-url: ${FRONTEND_URL:http://localhost:3000}\n',
  '  chatbot:\n    openai:\n      api-key: ${CHATBOT_OPENAI_API_KEY:}\n      model: ${CHATBOT_OPENAI_MODEL:gpt-4.1-mini}\n');
cpSync(join(plugin,'ui/CineBot.tsx'),join(destination,'frontend/components/CineBot.tsx'));
insertAfter('frontend/app/layout.tsx','import InputModalityManager from "@/components/InputModalityManager";\n',
  'import CineBot from "@/components/CineBot";\n');
insertAfter('frontend/app/layout.tsx','          <SiteFooter />\n','          <CineBot />\n');
const css = join(destination, 'frontend/app/globals.css');
writeFileSync(css,text(css)+text(join(plugin,'ui/cinebot.css')));
insertAfter('frontend/lib/interactive-ui-translations.ts',
  'export const LEGACY_INTERACTIVE_UI_EN: Readonly<Record<string, string>> = Object.freeze({\n',
  text(join(plugin,'ui/translations.txt')));
console.log('CineBooking Pro V78 + CineBot');
